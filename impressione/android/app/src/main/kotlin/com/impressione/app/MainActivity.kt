package com.impressione.app

import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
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
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.impressione.app/gold_icon"
        ).setMethodCallHandler { call, result ->
            if (call.method != "setGoldIconEnabled") {
                result.notImplemented()
                return@setMethodCallHandler
            }

            val enabled = call.argument<Boolean>("enabled")
            if (enabled == null) {
                result.error("INVALID_ARGUMENT", "Missing enabled flag.", null)
                return@setMethodCallHandler
            }

            val defaultIcon = ComponentName(this, "$packageName.DefaultIconAlias")
            val goldIcon = ComponentName(this, "$packageName.GoldIconAlias")
            try {
                if (enabled) {
                    packageManager.setComponentEnabledSetting(
                        goldIcon,
                        PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
                        PackageManager.DONT_KILL_APP
                    )
                    packageManager.setComponentEnabledSetting(
                        defaultIcon,
                        PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
                        PackageManager.DONT_KILL_APP
                    )
                } else {
                    packageManager.setComponentEnabledSetting(
                        defaultIcon,
                        PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
                        PackageManager.DONT_KILL_APP
                    )
                    packageManager.setComponentEnabledSetting(
                        goldIcon,
                        PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
                        PackageManager.DONT_KILL_APP
                    )
                }
                result.success(true)
            } catch (error: SecurityException) {
                result.error("ICON_CHANGE_FAILED", error.message, null)
            } catch (error: IllegalArgumentException) {
                result.error("ICON_CHANGE_FAILED", error.message, null)
            }
        }
    }
}

