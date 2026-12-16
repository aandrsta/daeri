package com.dimsseung.daeri

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar

class DaeriMemoryWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            updateSingleWidget(context, appWidgetManager, appWidgetId)
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle
    ) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        updateSingleWidget(context, appWidgetManager, appWidgetId, newOptions)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_MEMORY_SHUFFLE) {
            val widgetId = intent.getIntExtra(
                AppWidgetManager.EXTRA_APPWIDGET_ID,
                AppWidgetManager.INVALID_APPWIDGET_ID
            )
            if (widgetId == AppWidgetManager.INVALID_APPWIDGET_ID) return
            val items = loadMemoryItems(context)
            if (items.length() > 1) {
                val cur = getMemoryIndex(context, widgetId, items.length())
                val next = (cur + 1) % items.length()
                DaeriWidgetStore.prefs(context)
                    .edit()
                    .putInt("memory_idx_$widgetId", next)
                    .apply()
            }
            val manager = AppWidgetManager.getInstance(context)
            updateSingleWidget(context, manager, widgetId)
        }
    }

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        val editor = DaeriWidgetStore.prefs(context).edit()
        for (id in appWidgetIds) {
            editor.remove("memory_idx_$id")
            DaeriWidgetSizing.clearSizeMode(context, id)
        }
        editor.apply()
    }

    companion object {
        const val ACTION_MEMORY_SHUFFLE = "com.dimsseung.daeri.WIDGET_MEMORY_SHUFFLE"

        fun loadMemoryItems(context: Context): JSONArray =
            DaeriWidgetStore.loadJsonObject(context, DaeriWidgetStore.KEY_MEMORIES)
                ?.optJSONArray("items") ?: JSONArray()

        private fun getMemoryIndex(context: Context, widgetId: Int, count: Int): Int {
            if (count <= 0) return 0
            val saved = DaeriWidgetStore.prefs(context).getInt("memory_idx_$widgetId", -1)
            if (saved >= 0) return saved % count
            // Daily automatic rotation by day-of-year
            val dayOfYear = Calendar.getInstance().get(Calendar.DAY_OF_YEAR)
            return (dayOfYear + widgetId) % count
        }

        fun refreshAllWidgets(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, DaeriMemoryWidgetProvider::class.java)
            )
            for (id in ids) {
                updateSingleWidget(context, manager, id)
            }
        }

        fun updateSingleWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int,
            optionsOverride: Bundle? = null
        ) {
            val palette = DaeriWidgetStore.palette(context)
            val sizeMode = DaeriWidgetSizing.resolveAndPersist(
                context,
                appWidgetManager,
                appWidgetId,
                optionsOverride,
                defaultWidthDp = 160,
                defaultHeightDp = 160
            )
            val layoutRes = when (sizeMode) {
                DaeriWidgetSizeMode.COMPACT -> R.layout.widget_daeri_memory_compact
                DaeriWidgetSizeMode.WIDE -> R.layout.widget_daeri_memory_wide
                DaeriWidgetSizeMode.TALL, DaeriWidgetSizeMode.EXPANDED ->
                    R.layout.widget_daeri_memory_tall
            }
            val views = RemoteViews(context.packageName, layoutRes)

            views.setInt(R.id.memory_root, "setBackgroundResource", palette.bgDrawable)
            views.setTextColor(R.id.memory_empty_title, palette.textSecondary)
            views.setTextColor(R.id.memory_empty_sub, palette.accent)

            val items = loadMemoryItems(context)
            if (items.length() == 0) {
                views.setViewVisibility(R.id.memory_content, View.GONE)
                views.setViewVisibility(R.id.memory_empty, View.VISIBLE)
                val openHomePi = DaeriWidgetStore.createOpenRouteIntent(
                    context,
                    appWidgetId * 40 + 1,
                    "/"
                )
                views.setOnClickPendingIntent(R.id.memory_empty, openHomePi)
                appWidgetManager.updateAppWidget(appWidgetId, views)
                return
            }

            views.setViewVisibility(R.id.memory_content, View.VISIBLE)
            views.setViewVisibility(R.id.memory_empty, View.GONE)

            val idx = getMemoryIndex(context, appWidgetId, items.length())
            val item = items.optJSONObject(idx) ?: JSONObject()
            val kind = item.optString("kind", "daet")
            val photoPath = item.optString("photoPath", "")
            val caption = item.optString("caption", "")
            val dateLabel = item.optString("dateLabel", "")
            val location = item.optString("location", "")

            views.setInt(R.id.memory_photo, "setBackgroundResource", palette.photoPlaceholderDrawable)
            views.setInt(R.id.memory_btn_shuffle, "setBackgroundResource", palette.pillDrawable)
            views.setTextColor(R.id.memory_btn_shuffle, palette.accent)
            views.setTextColor(R.id.memory_date, palette.textSecondary)

            val footerMeta = buildList {
                if (dateLabel.isNotEmpty()) add(dateLabel)
                if (location.isNotEmpty() && sizeMode != DaeriWidgetSizeMode.COMPACT) add(location)
            }.joinToString(" · ")
            views.setTextViewText(R.id.memory_date, footerMeta.ifEmpty { "memory frame" })

            if (sizeMode != DaeriWidgetSizeMode.COMPACT) {
                views.setTextColor(R.id.memory_tag, palette.accent)
                views.setTextColor(R.id.memory_caption, palette.textPrimary)
                views.setTextViewText(
                    R.id.memory_tag,
                    if (kind == "rollcall") "weekly rollcall" else "memory frame"
                )
                if (caption.isNotEmpty()) {
                    views.setViewVisibility(R.id.memory_caption, View.VISIBLE)
                    views.setTextViewText(R.id.memory_caption, caption)
                } else {
                    views.setViewVisibility(R.id.memory_caption, View.GONE)
                }
            }

            val (wPx, hPx) = when (sizeMode) {
                DaeriWidgetSizeMode.COMPACT -> 240 to 240
                DaeriWidgetSizeMode.WIDE -> 220 to 220
                DaeriWidgetSizeMode.TALL -> 260 to 280
                DaeriWidgetSizeMode.EXPANDED -> 340 to 260
            }
            val bmp = DaeriWidgetStore.decodeRoundedBitmap(photoPath, wPx, hPx, 24f)
            if (bmp != null) {
                views.setImageViewBitmap(R.id.memory_photo, bmp)
            } else {
                views.setImageViewResource(R.id.memory_photo, palette.photoPlaceholderDrawable)
            }

            views.setViewVisibility(
                R.id.memory_btn_shuffle,
                if (items.length() > 1) View.VISIBLE else View.GONE
            )

            val route = if (kind == "rollcall") "/rollcall" else "/"
            val openPi = DaeriWidgetStore.createOpenRouteIntent(
                context,
                appWidgetId * 40 + 1,
                route
            )
            views.setOnClickPendingIntent(R.id.memory_photo, openPi)
            views.setOnClickPendingIntent(R.id.memory_date, openPi)

            val shuffleIntent = Intent(context, DaeriMemoryWidgetProvider::class.java).apply {
                action = ACTION_MEMORY_SHUFFLE
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
            }
            val shufflePi = PendingIntent.getBroadcast(
                context,
                appWidgetId * 40 + 2,
                shuffleIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.memory_btn_shuffle, shufflePi)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
