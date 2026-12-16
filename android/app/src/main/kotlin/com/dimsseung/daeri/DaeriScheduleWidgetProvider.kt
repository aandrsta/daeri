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
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale

class DaeriScheduleWidgetProvider : AppWidgetProvider() {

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
        if (action == ACTION_PREV_DAY || action == ACTION_NEXT_DAY || action == ACTION_TODAY) {
            val widgetId = intent.getIntExtra(
                AppWidgetManager.EXTRA_APPWIDGET_ID,
                AppWidgetManager.INVALID_APPWIDGET_ID
            )
            if (widgetId == AppWidgetManager.INVALID_APPWIDGET_ID) return
            val current = getDayOffset(context, widgetId)
            val next = when (action) {
                ACTION_PREV_DAY -> (current - 1).coerceAtLeast(MIN_OFFSET)
                ACTION_NEXT_DAY -> (current + 1).coerceAtMost(MAX_OFFSET)
                else -> 0
            }
            setDayOffset(context, widgetId, next)
            val manager = AppWidgetManager.getInstance(context)
            updateSingleWidget(context, manager, widgetId)
        }
    }

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val editor = prefs.edit()
        for (id in appWidgetIds) {
            editor.remove("offset_$id")
            editor.remove("offset_day_$id")
            DaeriWidgetSizing.clearSizeMode(context, id)
        }
        editor.apply()
    }

    companion object {
        const val PREFS_NAME = "daeri_schedule_widget"
        const val KEY_PAYLOAD = "schedule_payload"
        const val ACTION_PREV_DAY = "com.dimsseung.daeri.WIDGET_PREV_DAY"
        const val ACTION_NEXT_DAY = "com.dimsseung.daeri.WIDGET_NEXT_DAY"
        const val ACTION_TODAY = "com.dimsseung.daeri.WIDGET_TODAY"
        const val MIN_OFFSET = -1
        const val MAX_OFFSET = 13

        fun savePayload(context: Context, payloadJson: String) {
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putString(KEY_PAYLOAD, payloadJson)
                .apply()
            try {
                val root = JSONObject(payloadJson)
                val themeMode = root.optString("themeMode", "")
                if (themeMode.isNotEmpty()) {
                    DaeriWidgetStore.saveThemeMode(context, themeMode)
                }
            } catch (_: Exception) {
            }
        }

        fun refreshAllWidgets(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, DaeriScheduleWidgetProvider::class.java)
            )
            for (id in ids) {
                updateSingleWidget(context, manager, id)
            }
        }

        fun todayDateKey(): String {
            val fmt = SimpleDateFormat("yyyy-MM-dd", Locale.US)
            return fmt.format(Calendar.getInstance().time)
        }

        fun getDayOffset(context: Context, widgetId: Int): Int {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val storedDay = prefs.getString("offset_day_$widgetId", null)
            val today = todayDateKey()
            if (storedDay != null && storedDay != today) {
                prefs.edit()
                    .putInt("offset_$widgetId", 0)
                    .putString("offset_day_$widgetId", today)
                    .apply()
                return 0
            }
            return prefs.getInt("offset_$widgetId", 0).coerceIn(MIN_OFFSET, MAX_OFFSET)
        }

        private fun setDayOffset(context: Context, widgetId: Int, offset: Int) {
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putInt("offset_$widgetId", offset.coerceIn(MIN_OFFSET, MAX_OFFSET))
                .putString("offset_day_$widgetId", todayDateKey())
                .apply()
        }

        fun dateKeyForOffset(offset: Int): String {
            val cal = Calendar.getInstance()
            cal.add(Calendar.DAY_OF_YEAR, offset)
            return SimpleDateFormat("yyyy-MM-dd", Locale.US).format(cal.time)
        }

        fun loadItemsForDate(context: Context, dateKey: String): JSONArray {
            val unified = DaeriWidgetStore.loadJsonObject(context, DaeriWidgetStore.KEY_SCHEDULE)
            if (unified != null) {
                val days = unified.optJSONObject("days")
                if (days != null) return days.optJSONArray(dateKey) ?: JSONArray()
            }
            val raw = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getString(KEY_PAYLOAD, null) ?: return JSONArray()
            return try {
                val root = JSONObject(raw)
                val days = root.optJSONObject("days") ?: return JSONArray()
                days.optJSONArray(dateKey) ?: JSONArray()
            } catch (_: Exception) {
                JSONArray()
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
                defaultHeightDp = 180
            )
            val isNarrow = sizeMode == DaeriWidgetSizeMode.COMPACT ||
                sizeMode == DaeriWidgetSizeMode.TALL

            val offset = getDayOffset(context, appWidgetId)
            val cal = Calendar.getInstance()
            cal.add(Calendar.DAY_OF_YEAR, offset)
            val dateKey = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(cal.time)
            val headerDate = SimpleDateFormat(
                if (isNarrow) "d MMM" else "EEE, d MMM",
                Locale.US
            ).format(cal.time).lowercase(Locale.US)

            val items = loadItemsForDate(context, dateKey)
            val count = items.length()
            val relLabel = when (offset) {
                -1 -> "yesterday"
                0 -> "today"
                1 -> "tomorrow"
                else -> "+${offset}d"
            }
            val countLabel = if (count == 1) "1 item" else "$count items"

            val views = RemoteViews(context.packageName, R.layout.widget_daeri_schedule)

            // Apply synced Daeri app theme palette explicitly
            views.setInt(R.id.widget_root, "setBackgroundResource", palette.bgDrawable)
            views.setInt(R.id.widget_divider, "setBackgroundColor", palette.dividerColor)
            views.setTextColor(R.id.widget_date_title, palette.textPrimary)
            views.setTextColor(R.id.widget_subtitle, palette.textSecondary)
            views.setInt(R.id.widget_btn_prev, "setBackgroundResource", palette.pillDrawable)
            views.setInt(R.id.widget_btn_today, "setBackgroundResource", palette.pillDrawable)
            views.setInt(R.id.widget_btn_next, "setBackgroundResource", palette.pillDrawable)
            views.setTextColor(R.id.widget_btn_prev, palette.textPrimary)
            views.setTextColor(R.id.widget_btn_today, palette.accent)
            views.setTextColor(R.id.widget_btn_next, palette.textPrimary)
            views.setTextColor(R.id.widget_empty_title, palette.textSecondary)
            views.setTextColor(R.id.widget_empty_sub, palette.accent)

            // Responsive header controls
            views.setTextViewText(R.id.widget_date_title, headerDate)
            views.setTextViewText(
                R.id.widget_subtitle,
                if (isNarrow) "$relLabel · $count" else "$relLabel · $countLabel"
            )
            views.setViewVisibility(
                R.id.widget_btn_today,
                if (isNarrow) View.GONE else View.VISIBLE
            )

            // Bind scrollable RemoteViewsService
            val serviceIntent = Intent(context, DaeriScheduleWidgetService::class.java).apply {
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
                data = Uri.parse(toUri(Intent.URI_INTENT_SCHEME))
            }
            views.setRemoteAdapter(R.id.widget_schedule_list, serviceIntent)
            views.setEmptyView(R.id.widget_schedule_list, R.id.widget_empty_view)

            // Deep-link directly to Daeri Plan tab
            val openAppPi = DaeriWidgetStore.createOpenRouteIntent(
                context,
                appWidgetId * 10 + 1,
                "/health?tab=plan"
            )
            views.setOnClickPendingIntent(R.id.widget_title_area, openAppPi)
            views.setOnClickPendingIntent(R.id.widget_empty_view, openAppPi)
            views.setPendingIntentTemplate(R.id.widget_schedule_list, openAppPi)

            // Day navigation buttons (<, today, >)
            views.setOnClickPendingIntent(
                R.id.widget_btn_prev,
                actionPendingIntent(context, appWidgetId, ACTION_PREV_DAY, 2)
            )
            views.setOnClickPendingIntent(
                R.id.widget_btn_today,
                actionPendingIntent(context, appWidgetId, ACTION_TODAY, 3)
            )
            views.setOnClickPendingIntent(
                R.id.widget_btn_next,
                actionPendingIntent(context, appWidgetId, ACTION_NEXT_DAY, 4)
            )

            appWidgetManager.updateAppWidget(appWidgetId, views)
            appWidgetManager.notifyAppWidgetViewDataChanged(
                appWidgetId,
                R.id.widget_schedule_list
            )
        }

        private fun actionPendingIntent(
            context: Context,
            widgetId: Int,
            action: String,
            slot: Int
        ): PendingIntent {
            val intent = Intent(context, DaeriScheduleWidgetProvider::class.java).apply {
                this.action = action
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId)
            }
            return PendingIntent.getBroadcast(
                context,
                widgetId * 10 + slot,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }
    }
}
