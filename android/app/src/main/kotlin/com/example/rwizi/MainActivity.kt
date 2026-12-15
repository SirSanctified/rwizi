package com.example.rwizi

import android.os.Build
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// FlutterFragmentActivity, not FlutterActivity: local_auth shows the
// system biometric prompt as a fragment.
class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "rwizi/platform_info")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "describe" -> result.success(
                        mapOf(
                            "model" to deviceName(),
                            "os" to "Android",
                            "osVersion" to Build.VERSION.RELEASE,
                            "appVersion" to appVersion(),
                        ),
                    )
                    else -> result.notImplemented()
                }
            }
    }

    /** "Google Pixel 8"; just the model when it already starts with the maker. */
    private fun deviceName(): String {
        val maker = Build.MANUFACTURER.replaceFirstChar { it.uppercase() }
        val model = Build.MODEL
        return if (model.startsWith(maker, ignoreCase = true)) model else "$maker $model"
    }

    private fun appVersion(): String? =
        try {
            packageManager.getPackageInfo(packageName, 0).versionName
        } catch (e: Exception) {
            null
        }
}
