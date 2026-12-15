package com.dimsseung.daeri

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.dimsseung.daeri/home_widget"
        ).setMethodCallHandler { call, result ->
            if (call.method == "updateScheduleWidget") {
                val payload = call.argument<String>("payload")
                if (payload != null) {
                    DaeriScheduleWidgetProvider.savePayload(applicationContext, payload)
                    DaeriScheduleWidgetProvider.refreshAllWidgets(applicationContext)
                }
                result.success(null)
            } else {
                result.notImplemented()
            }
        }
    }
}
