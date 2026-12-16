package com.dimsseung.daeri

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.graphics.Paint
import android.view.View
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import org.json.JSONArray
import org.json.JSONObject

class DaeriScheduleWidgetService : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory {
        val widgetId = intent.getIntExtra(
            AppWidgetManager.EXTRA_APPWIDGET_ID,
            AppWidgetManager.INVALID_APPWIDGET_ID
        )
        return DaeriScheduleRemoteViewsFactory(applicationContext, widgetId)
    }
}

private class DaeriScheduleRemoteViewsFactory(
    private val context: Context,
    private val widgetId: Int
) : RemoteViewsService.RemoteViewsFactory {

    private var items: JSONArray = JSONArray()
    private var sizeMode: DaeriWidgetSizeMode = DaeriWidgetSizeMode.EXPANDED

    override fun onCreate() {
        reload()
    }

    override fun onDataSetChanged() {
        reload()
    }

    private fun reload() {
        val offset = DaeriScheduleWidgetProvider.getDayOffset(context, widgetId)
        val dateKey = DaeriScheduleWidgetProvider.dateKeyForOffset(offset)
        items = DaeriScheduleWidgetProvider.loadItemsForDate(context, dateKey)
        sizeMode = DaeriWidgetSizing.getPersistedSizeMode(context, widgetId)
    }

    override fun onDestroy() {
        items = JSONArray()
    }

    override fun getCount(): Int = items.length()

    override fun getViewAt(position: Int): RemoteViews {
        val palette = DaeriWidgetStore.palette(context)
        val isNarrow = sizeMode == DaeriWidgetSizeMode.COMPACT ||
            sizeMode == DaeriWidgetSizeMode.TALL
        val layoutRes = if (isNarrow) {
            R.layout.widget_daeri_schedule_item_compact
        } else {
            R.layout.widget_daeri_schedule_item
        }
        val rv = RemoteViews(context.packageName, layoutRes)
        if (position < 0 || position >= items.length()) return rv

        val obj: JSONObject = items.optJSONObject(position) ?: return rv
        val kind = obj.optString("kind", "event")
        val title = obj.optString("title", "")
        val time = obj.optString("time", "all day")
        val subtitle = obj.optString("subtitle", "")
        val isDone = obj.optBoolean("isDone", false)
        val colorInt = obj.optLong("color", 0xFFD98FA0L).toInt()

        rv.setInt(R.id.widget_item_root, "setBackgroundResource", palette.cardDrawable)
        rv.setInt(R.id.item_accent_bar, "setColorFilter", colorInt)
        rv.setTextViewText(R.id.item_time, time)
        rv.setTextColor(R.id.item_time, palette.textSecondary)
        rv.setTextViewText(R.id.item_title, title)
        rv.setTextColor(R.id.item_title, palette.textPrimary)

        if (isDone) {
            rv.setInt(
                R.id.item_title,
                "setPaintFlags",
                Paint.STRIKE_THRU_TEXT_FLAG or Paint.ANTI_ALIAS_FLAG
            )
            rv.setFloat(R.id.item_title, "setAlpha", 0.55f)
        } else {
            rv.setInt(R.id.item_title, "setPaintFlags", Paint.ANTI_ALIAS_FLAG)
            rv.setFloat(R.id.item_title, "setAlpha", 1.0f)
        }

        if (!isNarrow) {
            rv.setInt(R.id.item_badge, "setBackgroundResource", palette.pillDrawable)
            rv.setTextColor(R.id.item_badge, if (isDone) palette.sage else palette.accent)
            rv.setTextViewText(
                R.id.item_badge,
                if (isDone) "done" else if (kind == "task") "task" else "event"
            )
            if (subtitle.isNotEmpty() && sizeMode == DaeriWidgetSizeMode.EXPANDED) {
                rv.setViewVisibility(R.id.item_subtitle, View.VISIBLE)
                rv.setTextViewText(R.id.item_subtitle, subtitle)
                rv.setTextColor(R.id.item_subtitle, palette.textSecondary)
            } else {
                rv.setViewVisibility(R.id.item_subtitle, View.GONE)
            }
        }

        rv.setOnClickFillInIntent(R.id.widget_item_root, Intent())
        return rv
    }

    override fun getLoadingView(): RemoteViews? = null

    override fun getViewTypeCount(): Int = 2

    override fun getItemId(position: Int): Long = position.toLong()

    override fun hasStableIds(): Boolean = false
}
