package com.dimsseung.daeri

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject

class DaeriMediaWidgetProvider : AppWidgetProvider() {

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
        val action = intent.action ?: return
        val widgetId = intent.getIntExtra(
            AppWidgetManager.EXTRA_APPWIDGET_ID,
            AppWidgetManager.INVALID_APPWIDGET_ID
        )
        if (widgetId == AppWidgetManager.INVALID_APPWIDGET_ID) return

        when (action) {
            ACTION_MEDIA_PREV, ACTION_MEDIA_NEXT -> {
                val items = loadMediaItems(context)
                if (items.length() > 1) {
                    val cur = getSelectedIndex(context, widgetId)
                    val delta = if (action == ACTION_MEDIA_NEXT) 1 else -1
                    val next = ((cur + delta) % items.length() + items.length()) % items.length()
                    setSelectedIndex(context, widgetId, next)
                }
                val manager = AppWidgetManager.getInstance(context)
                updateSingleWidget(context, manager, widgetId)
            }
            ACTION_MEDIA_PLUS_ONE -> {
                handleQuickPlusOne(context, widgetId)
                refreshAllWidgets(context)
            }
        }
    }

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        val editor = DaeriWidgetStore.prefs(context).edit()
        for (id in appWidgetIds) {
            editor.remove("media_idx_$id")
            DaeriWidgetSizing.clearSizeMode(context, id)
        }
        editor.apply()
    }

    companion object {
        const val ACTION_MEDIA_PREV = "com.dimsseung.daeri.WIDGET_MEDIA_PREV"
        const val ACTION_MEDIA_NEXT = "com.dimsseung.daeri.WIDGET_MEDIA_NEXT"
        const val ACTION_MEDIA_PLUS_ONE = "com.dimsseung.daeri.WIDGET_MEDIA_PLUS_ONE"

        fun loadMediaRoot(context: Context): JSONObject? =
            DaeriWidgetStore.loadJsonObject(context, DaeriWidgetStore.KEY_MEDIA)

        fun loadMediaItems(context: Context): JSONArray =
            loadMediaRoot(context)?.optJSONArray("items") ?: JSONArray()

        private fun getSelectedIndex(context: Context, widgetId: Int): Int =
            DaeriWidgetStore.prefs(context).getInt("media_idx_$widgetId", 0).coerceAtLeast(0)

        private fun setSelectedIndex(context: Context, widgetId: Int, index: Int) {
            DaeriWidgetStore.prefs(context).edit().putInt("media_idx_$widgetId", index).apply()
        }

        private fun handleQuickPlusOne(context: Context, widgetId: Int) {
            val root = loadMediaRoot(context) ?: return
            val items = root.optJSONArray("items") ?: return
            if (items.length() == 0) return
            val idx = getSelectedIndex(context, widgetId).coerceIn(0, items.length() - 1)
            val item = items.optJSONObject(idx) ?: return
            val id = item.optString("id", "")
            if (id.isEmpty()) return

            val currentProg = item.optInt("progress", 0)
            val total = item.optInt("total", 0)
            val nextProg = if (total > 0) (currentProg + 1).coerceAtMost(total) else (currentProg + 1)
            if (nextProg == currentProg) return

            item.put("progress", nextProg)
            if (total > 0 && nextProg >= total) {
                item.put("status", "completed")
            }
            DaeriWidgetStore.saveJsonObject(context, DaeriWidgetStore.KEY_MEDIA, root)
            DaeriWidgetStore.enqueuePendingAction(context, "media_increment", id, 1)
        }

        fun refreshAllWidgets(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, DaeriMediaWidgetProvider::class.java)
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
                defaultWidthDp = 250,
                defaultHeightDp = 120
            )
            val layoutRes = when (sizeMode) {
                DaeriWidgetSizeMode.COMPACT -> R.layout.widget_daeri_media_compact
                DaeriWidgetSizeMode.WIDE -> R.layout.widget_daeri_media_wide
                DaeriWidgetSizeMode.TALL, DaeriWidgetSizeMode.EXPANDED ->
                    R.layout.widget_daeri_media_tall
            }
            val views = RemoteViews(context.packageName, layoutRes)

            // Theme surface & empty state
            views.setInt(R.id.media_root, "setBackgroundResource", palette.bgDrawable)
            views.setTextColor(R.id.media_empty_title, palette.textSecondary)
            views.setTextColor(R.id.media_empty_sub, palette.accent)

            val openMediaPi = DaeriWidgetStore.createOpenRouteIntent(
                context,
                appWidgetId * 20 + 1,
                "/media"
            )
            views.setOnClickPendingIntent(R.id.media_empty, openMediaPi)

            val root = loadMediaRoot(context)
            val items = root?.optJSONArray("items") ?: JSONArray()
            val isFallback = root?.optBoolean("isFallback", false) ?: false

            if (items.length() == 0) {
                views.setViewVisibility(R.id.media_content, View.GONE)
                views.setViewVisibility(R.id.media_empty, View.VISIBLE)
                appWidgetManager.updateAppWidget(appWidgetId, views)
                return
            }

            views.setViewVisibility(R.id.media_content, View.VISIBLE)
            views.setViewVisibility(R.id.media_empty, View.GONE)

            val idx = getSelectedIndex(context, appWidgetId).coerceIn(0, items.length() - 1)
            val item = items.optJSONObject(idx) ?: JSONObject()
            val title = item.optString("title", "untitled")
            val unit = item.optString("unit", "ep")
            val status = item.optString("status", "watching")
            val progress = item.optInt("progress", 0)
            val total = item.optInt("total", 0)
            val coverPath = item.optString("coverPath", "")

            val progText = if (total > 0) "$unit $progress/$total" else "$unit $progress"
            val pct = when {
                total > 0 -> ((progress * 100f) / total).toInt().coerceIn(0, 100)
                progress > 0 -> 40
                else -> 0
            }

            // Apply theme colors
            views.setTextColor(R.id.media_header_label, palette.accent)
            views.setTextColor(R.id.media_title, palette.textPrimary)
            views.setTextColor(R.id.media_progress_text, palette.textSecondary)
            views.setTextColor(R.id.media_counter, palette.textSecondary)
            views.setInt(R.id.media_cover, "setBackgroundResource", palette.photoPlaceholderDrawable)
            views.setInt(R.id.media_btn_prev, "setBackgroundResource", palette.pillDrawable)
            views.setInt(R.id.media_btn_next, "setBackgroundResource", palette.pillDrawable)
            views.setInt(R.id.media_btn_plus, "setBackgroundResource", palette.accentPillDrawable)
            views.setTextColor(R.id.media_btn_prev, palette.textPrimary)
            views.setTextColor(R.id.media_btn_next, palette.textPrimary)
            views.setTextColor(R.id.media_btn_plus, palette.onAccent)

            val headerText = when {
                sizeMode == DaeriWidgetSizeMode.COMPACT -> "today media"
                isFallback -> "recent media · $status"
                else -> "today media · $status"
            }
            views.setTextViewText(R.id.media_header_label, headerText)
            views.setTextViewText(R.id.media_title, title)
            views.setTextViewText(R.id.media_progress_text, progText)
            views.setTextViewText(R.id.media_counter, "${idx + 1}/${items.length()}")
            views.setTextViewText(
                R.id.media_btn_plus,
                if (sizeMode == DaeriWidgetSizeMode.WIDE) "$unit +1" else "+1"
            )

            // Hide prev/next if only 1 media item
            val navVis = if (items.length() > 1) View.VISIBLE else View.GONE
            views.setViewVisibility(R.id.media_btn_prev, navVis)
            views.setViewVisibility(R.id.media_btn_next, navVis)

            // Cover bitmap
            val coverBmp = DaeriWidgetStore.decodeRoundedBitmap(coverPath, 150, 215, 18f)
            if (coverBmp != null) {
                views.setImageViewBitmap(R.id.media_cover, coverBmp)
            } else {
                views.setImageViewResource(R.id.media_cover, palette.photoPlaceholderDrawable)
            }

            // Progress bar & extra tall/expanded views
            if (sizeMode != DaeriWidgetSizeMode.COMPACT) {
                views.setViewVisibility(
                    R.id.media_progress_bar_light,
                    if (palette.isDark) View.GONE else View.VISIBLE
                )
                views.setViewVisibility(
                    R.id.media_progress_bar_dark,
                    if (palette.isDark) View.VISIBLE else View.GONE
                )
                views.setProgressBar(R.id.media_progress_bar_light, 100, pct, false)
                views.setProgressBar(R.id.media_progress_bar_dark, 100, pct, false)
            }

            if (sizeMode == DaeriWidgetSizeMode.TALL || sizeMode == DaeriWidgetSizeMode.EXPANDED) {
                views.setInt(R.id.media_featured_card, "setBackgroundResource", palette.cardDrawable)
                views.setInt(R.id.media_divider, "setBackgroundColor", palette.dividerColor)
                val serviceIntent = Intent(context, DaeriMediaWidgetService::class.java).apply {
                    putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
                    data = Uri.parse(toUri(Intent.URI_INTENT_SCHEME))
                }
                views.setRemoteAdapter(R.id.media_list, serviceIntent)
                views.setPendingIntentTemplate(R.id.media_list, openMediaPi)
            }

            // Click bindings
            views.setOnClickPendingIntent(R.id.media_cover, openMediaPi)
            views.setOnClickPendingIntent(R.id.media_title, openMediaPi)
            views.setOnClickPendingIntent(
                R.id.media_btn_prev,
                actionPendingIntent(context, appWidgetId, ACTION_MEDIA_PREV, 2)
            )
            views.setOnClickPendingIntent(
                R.id.media_btn_next,
                actionPendingIntent(context, appWidgetId, ACTION_MEDIA_NEXT, 3)
            )
            views.setOnClickPendingIntent(
                R.id.media_btn_plus,
                actionPendingIntent(context, appWidgetId, ACTION_MEDIA_PLUS_ONE, 4)
            )

            appWidgetManager.updateAppWidget(appWidgetId, views)
            if (sizeMode == DaeriWidgetSizeMode.TALL || sizeMode == DaeriWidgetSizeMode.EXPANDED) {
                appWidgetManager.notifyAppWidgetViewDataChanged(appWidgetId, R.id.media_list)
            }
        }

        private fun actionPendingIntent(
            context: Context,
            widgetId: Int,
            action: String,
            slot: Int
        ): PendingIntent {
            val intent = Intent(context, DaeriMediaWidgetProvider::class.java).apply {
                this.action = action
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId)
            }
            return PendingIntent.getBroadcast(
                context,
                widgetId * 20 + slot,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }
    }
}
