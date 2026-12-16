package com.dimsseung.daeri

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

class DaeriHabitsWidgetProvider : AppWidgetProvider() {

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

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        for (id in appWidgetIds) {
            DaeriWidgetSizing.clearSizeMode(context, id)
        }
    }

    companion object {
        fun loadHabitsRoot(context: Context): JSONObject? =
            DaeriWidgetStore.loadJsonObject(context, DaeriWidgetStore.KEY_HABITS)

        fun loadHabitItems(context: Context): JSONArray =
            loadHabitsRoot(context)?.optJSONArray("items") ?: JSONArray()

        fun refreshAllWidgets(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, DaeriHabitsWidgetProvider::class.java)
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
            val isNarrow = sizeMode == DaeriWidgetSizeMode.COMPACT ||
                sizeMode == DaeriWidgetSizeMode.TALL

            val root = loadHabitsRoot(context)
            val done = root?.optInt("doneCount", 0) ?: 0
            val total = root?.optInt("totalCount", 0) ?: 0
            val pct = if (total > 0) ((done * 100f) / total).toInt().coerceIn(0, 100) else 0

            val views = RemoteViews(context.packageName, R.layout.widget_daeri_habits)
            views.setInt(R.id.habits_root, "setBackgroundResource", palette.bgDrawable)
            views.setTextColor(R.id.habits_title, palette.textPrimary)
            views.setInt(R.id.habits_count_pill, "setBackgroundResource", palette.pillDrawable)
            views.setTextColor(
                R.id.habits_count_pill,
                if (total > 0 && done >= total) palette.sage else palette.accent
            )
            views.setTextColor(R.id.habits_empty_title, palette.textSecondary)
            views.setTextColor(R.id.habits_empty_sub, palette.accent)

            views.setTextViewText(
                R.id.habits_title,
                if (isNarrow) "habits" else "today's habits"
            )
            views.setTextViewText(
                R.id.habits_count_pill,
                if (isNarrow) "$done/$total" else "$done/$total done"
            )

            views.setViewVisibility(
                R.id.habits_progress_light,
                if (palette.isDark) View.GONE else View.VISIBLE
            )
            views.setViewVisibility(
                R.id.habits_progress_dark,
                if (palette.isDark) View.VISIBLE else View.GONE
            )
            views.setProgressBar(R.id.habits_progress_light, 100, pct, false)
            views.setProgressBar(R.id.habits_progress_dark, 100, pct, false)

            val serviceIntent = Intent(context, DaeriHabitsWidgetService::class.java).apply {
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
                data = Uri.parse(toUri(Intent.URI_INTENT_SCHEME))
            }
            views.setRemoteAdapter(R.id.habits_list, serviceIntent)
            views.setEmptyView(R.id.habits_list, R.id.habits_empty)

            val openHabitsPi = DaeriWidgetStore.createOpenRouteIntent(
                context,
                appWidgetId * 30 + 1,
                "/health?tab=habits"
            )
            views.setOnClickPendingIntent(R.id.habits_header, openHabitsPi)
            views.setOnClickPendingIntent(R.id.habits_empty, openHabitsPi)
            views.setPendingIntentTemplate(R.id.habits_list, openHabitsPi)

            appWidgetManager.updateAppWidget(appWidgetId, views)
            appWidgetManager.notifyAppWidgetViewDataChanged(appWidgetId, R.id.habits_list)
        }
    }
}
