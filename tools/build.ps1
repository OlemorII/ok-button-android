# Builds ok-button.apk from sources using Android build-tools only
# (aapt2 + javac + d8 + zipalign + apksigner). No Gradle required.
param(
    [Parameter(Mandatory = $true)][string]$SdkPath,
    [string]$ProjectRoot = (Split-Path $PSScriptRoot -Parent),
    [string]$OutputApk = "",
    [string]$WorkDir = (Join-Path $env:TEMP "okbuild")
)

$ErrorActionPreference = "Stop"
function Fail($msg) { Write-Host "BUILD FAILED: $msg" -ForegroundColor Red; exit 1 }

$bt = Join-Path $SdkPath "build-tools\34.0.0"
$aj = Join-Path $SdkPath "platforms\android-34\android.jar"
$d8Jar = Join-Path $bt "lib\d8.jar"
foreach ($p in @($bt, $aj, $d8Jar)) { if (-not (Test-Path $p)) { Fail "missing $p" } }
if (-not $OutputApk) { $OutputApk = Join-Path $ProjectRoot "ok-button.apk" }

if (Test-Path $WorkDir) { Remove-Item $WorkDir -Recurse -Force }
$dirs = @("gen", "classes", "dex", "extract", "src", "apk", "res", "compiled")
foreach ($d in $dirs) { New-Item -ItemType Directory -Force -Path (Join-Path $WorkDir $d) | Out-Null }

Copy-Item (Join-Path $ProjectRoot "AndroidManifest.xml") (Join-Path $WorkDir "src\AndroidManifest.xml") -Force
Copy-Item (Join-Path $ProjectRoot "src\com") (Join-Path $WorkDir "src\com") -Recurse -Force
Copy-Item (Join-Path $ProjectRoot "res\*") (Join-Path $WorkDir "res") -Recurse -Force

# 1. Compile resources (values/strings.xml -> .flat), then link manifest + resources
& (Join-Path $bt "aapt2.exe") compile --dir (Join-Path $WorkDir "res") -o (Join-Path $WorkDir "compiled\res.zip")
if ($LASTEXITCODE -ne 0) { Fail "aapt2 compile" }

& (Join-Path $bt "aapt2.exe") link `
    --manifest (Join-Path $WorkDir "src\AndroidManifest.xml") `
    -I $aj -o (Join-Path $WorkDir "apk\base.apk") `
    --java (Join-Path $WorkDir "gen") `
    --min-sdk-version 21 --target-sdk-version 34 `
    (Join-Path $WorkDir "compiled\res.zip")
if ($LASTEXITCODE -ne 0) { Fail "aapt2 link" }

# 2. Java -> class files
$sources = Get-ChildItem (Join-Path $WorkDir "src") -Recurse -Filter *.java | ForEach-Object { $_.FullName }
& javac --release 8 -nowarn -cp $aj -d (Join-Path $WorkDir "classes") $sources
if ($LASTEXITCODE -ne 0) { Fail "javac" }

# 3. class files -> classes.dex
$classes = Get-ChildItem (Join-Path $WorkDir "classes") -Recurse -Filter *.class | ForEach-Object { $_.FullName }
& java -cp $d8Jar com.android.tools.r8.D8 --lib $aj --min-api 21 --output (Join-Path $WorkDir "dex") $classes
if ($LASTEXITCODE -ne 0) { Fail "d8" }
$dexFile = Join-Path $WorkDir "dex\classes.dex"
if (-not (Test-Path $dexFile)) { Fail "classes.dex was not produced" }

# 4. Unpack manifest/resources from the base APK
tar -xf (Join-Path $WorkDir "apk\base.apk") -C (Join-Path $WorkDir "extract")
foreach ($f in @("AndroidManifest.xml", "resources.arsc")) {
    if (-not (Test-Path (Join-Path $WorkDir "extract\$f"))) { Fail "base APK is missing $f" }
}

# 5. Zip everything ourselves, STORED entries (resources.arsc must be uncompressed)
$node = (Get-Command node).Source
& $node (Join-Path $PSScriptRoot "makeapk.js") `
    (Join-Path $WorkDir "extract\AndroidManifest.xml") `
    (Join-Path $WorkDir "extract\resources.arsc") `
    $dexFile `
    (Join-Path $WorkDir "apk\unaligned.apk")
if ($LASTEXITCODE -ne 0) { Fail "makeapk.js" }

# 6. Align
& (Join-Path $bt "zipalign.exe") -f -p 4 (Join-Path $WorkDir "apk\unaligned.apk") (Join-Path $WorkDir "apk\aligned.apk")
if ($LASTEXITCODE -ne 0) { Fail "zipalign" }

# 7. Debug signing key
$ks = Join-Path $WorkDir "debug.keystore"
& keytool -genkeypair -keystore $ks -storepass android -keypass android `
    -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 10000 `
    -dname "CN=Android Debug,O=Android,C=US" 2>&1 | Out-Null
if ($LASTEXITCODE -ne 0) { Fail "keytool" }

# 8. Sign (v1 + v2 + v3)
& (Join-Path $bt "apksigner.bat") sign --ks $ks --ks-pass pass:android --key-pass pass:android `
    --out $OutputApk (Join-Path $WorkDir "apk\aligned.apk")
if ($LASTEXITCODE -ne 0) { Fail "apksigner sign" }

$verify = & (Join-Path $bt "apksigner.bat") verify --print-certs --verbose $OutputApk 2>&1
$verify | Select-String -Pattern "Verifies|Verified using v1|Verified using v2|Signer #1 certificate DN" | ForEach-Object { $_.Line }
if ($LASTEXITCODE -ne 0) { Fail "apksigner verify" }

Write-Host ""
Write-Host "OK: $OutputApk ($((Get-Item $OutputApk).Length) bytes)"
Write-Host "work dir: $WorkDir"
