package com.impressione.app

import android.content.ActivityNotFoundException
import android.content.Intent
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.impressione.app/print_settings"
        ).setMethodCallHandler { call, result ->
            if (call.method != "openPrintSettings") {
                result.notImplemented()
                return@setMethodCallHandler
            }

            try {
                startActivity(Intent(Settings.ACTION_PRINT_SETTINGS))
                result.success(null)
            } catch (error: ActivityNotFoundException) {
                result.error(
                    "PRINT_SETTINGS_UNAVAILABLE",
                    "As configurações de impressão não estão disponíveis neste Android.",
                    error.message
                )
            }
        }
    }
}

