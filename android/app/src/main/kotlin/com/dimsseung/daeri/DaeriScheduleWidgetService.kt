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
    }

    override fun onDestroy() {
        items = JSONArray()
    }

    override fun getCount(): Int = items.length()

    override fun getViewAt(position: Int): RemoteViews {
        val rv = RemoteViews(context.packageName, R.layout.widget_daeri_schedule_item)
        if (position < 0 || position >= items.length()) return rv

        val obj: JSONObject = items.optJSONObject(position) ?: return rv
        val kind = obj.optString("kind", "event")
        val title = obj.optString("title", "")
        val time = obj.optString("time", "all day")
        val subtitle = obj.optString("subtitle", "")
        val isDone = obj.optBoolean("isDone", false)
        val colorInt = obj.optLong("color", 0xFFD98FA0L).toInt()

        rv.setInt(R.id.item_accent_bar, "setColorFilter", colorInt)
        rv.setTextViewText(R.id.item_time, time)
        rv.setTextViewText(R.id.item_title, title)

        if (isDone) {
            rv.setInt(
                R.id.item_title,
                "setPaintFlags",
                Paint.STRIKE_THRU_TEXT_FLAG or Paint.ANTI_ALIAS_FLAG
            )
            rv.setFloat(R.id.item_title, "setAlpha", 0.55f)
            rv.setTextViewText(R.id.item_badge, "done")
        } else {
            rv.setInt(R.id.item_title, "setPaintFlags", Paint.ANTI_ALIAS_FLAG)
            rv.setFloat(R.id.item_title, "setAlpha", 1.0f)
            rv.setTextViewText(R.id.item_badge, if (kind == "task") "task" else "event")
        }

        if (subtitle.isNotEmpty()) {
            rv.setViewVisibility(R.id.item_subtitle, View.VISIBLE)
            rv.setTextViewText(R.id.item_subtitle, subtitle)
        } else {
            rv.setViewVisibility(R.id.item_subtitle, View.GONE)
        }

        rv.setOnClickFillInIntent(R.id.widget_item_root, Intent())
        return rv
    }

    override fun getLoadingView(): RemoteViews? = null

    override fun getViewTypeCount(): Int = 1

    override fun getItemId(position: Int): Long = position.toLong()

    override fun hasStableIds(): Boolean = false
}
