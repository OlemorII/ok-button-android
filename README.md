# OK Button — минимальное Android-приложение

Готовый файл: **`ok-button.apk`** (~12,4 КБ).

## Что делает

Одно окно (`Activity`), по центру экрана — кнопка с надписью **ОК**.
Нажатие на кнопку закрывает приложение (`finish()` → возврат на рабочий стол).

## Установка

1. Скопировать `ok-button.apk` на телефон (кабель, облако, мессенджер).
2. Открыть файл в проводнике телефона.
3. Разрешить установку из этого источника, если система спросит
   («Установка неизвестных приложений»).
4. Запустить приложение «ОК» из списка приложений.

APK подписан отладочным ключом (`CN=Android Debug`), поэтому подходит для личной
установки. Для публикации в Google Play нужен собственный релизный ключ.

## Параметры сборки

| Параметр | Значение |
|---|---|
| package | `com.example.okexit` |
| версия | 1.0 (versionCode 1) |
| minSdkVersion | 21 (Android 5.0) |
| targetSdkVersion | 34 (Android 14) |
| тема | `@android:style/Theme.DeviceDefault.Light.NoActionBar` |
| подписи | APK Signature Scheme v1 + v2 + v3 |
| размер | 12 691 байт |

## Исходники

```
ok-button-app/
├── AndroidManifest.xml                     манифест (launcher-activity)
├── res/values/strings.xml                  строка app_name = "ОК"
├── src/com/example/okexit/MainActivity.java  весь UI создаётся кодом
├── tools/makeapk.js                        сборка ZIP (STORED-записи) + crc32
└── tools/build.ps1                         сборка и подпись APK
```

UI собирается в коде: `FrameLayout` + `Button` с `layout_gravity = CENTER`,
отступы и размер шрифта в dp/sp, обработчик — сама Activity
(`implements View.OnClickListener`).

## Пересборка

Нужны JDK (есть `javac`, `keytool`) и Android build-tools 34.0.0 + platform android-34:

```powershell
.\tools\build.ps1 -SdkPath "C:\path\to\android-sdk"
```

Скрипт выполняет: `aapt2 compile` → `aapt2 link` → `javac --release 8` →
`d8` → упаковка ZIP без сжатия (`resources.arsc` должен быть несжатым) →
`zipalign -p 4` → подпись `apksigner` (ключ создаётся заново в рабочем каталоге).
