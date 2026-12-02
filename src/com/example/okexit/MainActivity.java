package com.example.okexit;

import android.app.Activity;
import android.os.Bundle;
import android.util.TypedValue;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.FrameLayout;

/**
 * Single screen: one button, centred, labelled "ОК".
 * Tapping it closes the app.
 */
public class MainActivity extends Activity implements View.OnClickListener {

    private Button okButton;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        FrameLayout root = new FrameLayout(this);

        okButton = new Button(this);
        okButton.setText("ОК");
        okButton.setTextSize(TypedValue.COMPLEX_UNIT_SP, 22f);
        okButton.setAllCaps(false);

        int horizontal = (int) TypedValue.applyDimension(
                TypedValue.COMPLEX_UNIT_DIP, 56f, getResources().getDisplayMetrics());
        int vertical = (int) TypedValue.applyDimension(
                TypedValue.COMPLEX_UNIT_DIP, 14f, getResources().getDisplayMetrics());
        okButton.setPadding(horizontal, vertical, horizontal, vertical);

        FrameLayout.LayoutParams params = new FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.WRAP_CONTENT,
                ViewGroup.LayoutParams.WRAP_CONTENT);
        params.gravity = Gravity.CENTER;
        okButton.setLayoutParams(params);

        okButton.setOnClickListener(this);

        root.addView(okButton);
        setContentView(root);
    }

    @Override
    public void onClick(View v) {
        finish();
    }
}
