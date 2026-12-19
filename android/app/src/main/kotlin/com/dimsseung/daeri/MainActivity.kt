package com.dimsseung.daeri

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val rollcallGallery = RollcallGallery(this)
    private var widgetChannel: MethodChannel? = null
    private var pendingWidgetRoute: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "daeri/rollcall_gallery")
            .setMethodCallHandler(rollcallGallery)
        captureRouteFromIntent(intent)

        val channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.dimsseung.daeri/home_widget"
        )
        widgetChannel = channel

        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "updateAllWidgets" -> {
                    val payload = call.argument<String>("payload")
                    if (payload != null) {
                        DaeriWidgetStore.saveAllPayloads(applicationContext, payload)
                        DaeriWidgetStore.refreshAllWidgets(applicationContext)
                    }
                    result.success(null)
                }
                "updateScheduleWidget" -> {
                    val payload = call.argument<String>("payload")
                    val themeMode = call.argument<String>("themeMode")
                    if (themeMode != null && themeMode.isNotEmpty()) {
                        DaeriWidgetStore.saveThemeMode(applicationContext, themeMode)
                    }
                    if (payload != null) {
                        DaeriScheduleWidgetProvider.savePayload(applicationContext, payload)
                        DaeriScheduleWidgetProvider.refreshAllWidgets(applicationContext)
                    }
                    result.success(null)
                }
                "consumePendingActions" -> {
                    val json = DaeriWidgetStore.consumePendingActionsJson(applicationContext)
                    result.success(json)
                }
                "consumeInitialWidgetRoute" -> {
                    val route = pendingWidgetRoute
                    pendingWidgetRoute = null
                    result.success(route)
                }
                else -> result.notImplemented()
            }
        }
    }

    @Deprecated("FlutterActivity dispatches activity results through this callback")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (!rollcallGallery.handleResult(requestCode, resultCode, data)) {
            super.onActivityResult(requestCode, resultCode, data)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val route = captureRouteFromIntent(intent)
        if (!route.isNullOrEmpty()) {
            widgetChannel?.invokeMethod("onWidgetRoute", route)
            pendingWidgetRoute = null
        }
    }

    private fun captureRouteFromIntent(intent: Intent?): String? {
        val route = intent?.getStringExtra(DaeriWidgetStore.EXTRA_WIDGET_ROUTE)
        if (!route.isNullOrBlank()) {
            pendingWidgetRoute = route
            intent.removeExtra(DaeriWidgetStore.EXTRA_WIDGET_ROUTE)
            return route
        }
        return null
    }
}
