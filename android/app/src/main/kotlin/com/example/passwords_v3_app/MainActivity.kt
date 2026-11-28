package com.example.passwords_v3_app

import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Verhindert System-Screenshots und App-Switcher-Vorschauen des Tresors
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }
}
