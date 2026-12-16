package com.dimsseung.daeri

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import org.json.JSONArray
import org.json.JSONObject

class DaeriMediaWidgetService : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory {
        val widgetId = intent.getIntExtra(
            AppWidgetManager.EXTRA_APPWIDGET_ID,
            AppWidgetManager.INVALID_APPWIDGET_ID
        )
        return DaeriMediaRemoteViewsFactory(applicationContext, widgetId)
    }
}

private class DaeriMediaRemoteViewsFactory(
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
        items = DaeriMediaWidgetProvider.loadMediaItems(context)
    }

    override fun onDestroy() {
        items = JSONArray()
    }

    override fun getCount(): Int = items.length()

    override fun getViewAt(position: Int): RemoteViews {
        val palette = DaeriWidgetStore.palette(context)
        val rv = RemoteViews(context.packageName, R.layout.widget_daeri_media_item)
        if (position < 0 || position >= items.length()) return rv

        val obj: JSONObject = items.optJSONObject(position) ?: return rv
        val title = obj.optString("title", "")
        val status = obj.optString("status", "watching")
        val unit = obj.optString("unit", "ep")
        val progress = obj.optInt("progress", 0)
        val total = obj.optInt("total", 0)
        val progLabel = if (total > 0) "$unit $progress/$total" else "$unit $progress"

        rv.setInt(R.id.media_item_root, "setBackgroundResource", palette.cardDrawable)
        rv.setTextViewText(R.id.media_item_title, title)
        rv.setTextColor(R.id.media_item_title, palette.textPrimary)
        rv.setTextViewText(R.id.media_item_sub, status)
        rv.setTextColor(R.id.media_item_sub, palette.textSecondary)
        rv.setInt(R.id.media_item_prog, "setBackgroundResource", palette.pillDrawable)
        rv.setTextViewText(R.id.media_item_prog, progLabel)
        rv.setTextColor(R.id.media_item_prog, palette.accent)
        rv.setOnClickFillInIntent(R.id.media_item_root, Intent())
        return rv
    }

    override fun getLoadingView(): RemoteViews? = null
    override fun getViewTypeCount(): Int = 1
    override fun getItemId(position: Int): Long = position.toLong()
    override fun hasStableIds(): Boolean = false
}
