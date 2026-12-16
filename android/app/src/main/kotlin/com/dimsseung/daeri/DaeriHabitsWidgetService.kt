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

class DaeriHabitsWidgetService : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory {
        val widgetId = intent.getIntExtra(
            AppWidgetManager.EXTRA_APPWIDGET_ID,
            AppWidgetManager.INVALID_APPWIDGET_ID
        )
        return DaeriHabitsRemoteViewsFactory(applicationContext, widgetId)
    }
}

private class DaeriHabitsRemoteViewsFactory(
    private val context: Context,
    private val widgetId: Int
) : RemoteViewsService.RemoteViewsFactory {

    private var items: JSONArray = JSONArray()
    private var sizeMode: DaeriWidgetSizeMode = DaeriWidgetSizeMode.COMPACT

    override fun onCreate() {
        reload()
    }

    override fun onDataSetChanged() {
        reload()
    }

    private fun reload() {
        items = DaeriHabitsWidgetProvider.loadHabitItems(context)
        sizeMode = DaeriWidgetSizing.getPersistedSizeMode(context, widgetId)
    }

    override fun onDestroy() {
        items = JSONArray()
    }

    override fun getCount(): Int = items.length()

    override fun getViewAt(position: Int): RemoteViews {
        val palette = DaeriWidgetStore.palette(context)
        val rv = RemoteViews(context.packageName, R.layout.widget_daeri_habit_item)
        if (position < 0 || position >= items.length()) return rv

        val obj: JSONObject = items.optJSONObject(position) ?: return rv
        val name = obj.optString("name", "")
        val icon = obj.optString("icon", "✨")
        val colorInt = obj.optLong("color", 0xFFB5C9B7L).toInt()
        val done = obj.optBoolean("done", false)
        val progress = obj.optInt("progress", 0)
        val target = obj.optInt("target", 1).coerceAtLeast(1)
        val streak = obj.optInt("streak", 0)

        rv.setInt(R.id.habit_item_root, "setBackgroundResource", palette.cardDrawable)
        rv.setInt(R.id.habit_accent_bar, "setColorFilter", colorInt)
        rv.setTextViewText(R.id.habit_icon, icon)
        rv.setTextViewText(R.id.habit_name, name)
        rv.setTextColor(R.id.habit_name, palette.textPrimary)

        if (done) {
            rv.setInt(
                R.id.habit_name,
                "setPaintFlags",
                Paint.STRIKE_THRU_TEXT_FLAG or Paint.ANTI_ALIAS_FLAG
            )
            rv.setFloat(R.id.habit_name, "setAlpha", 0.55f)
        } else {
            rv.setInt(R.id.habit_name, "setPaintFlags", Paint.ANTI_ALIAS_FLAG)
            rv.setFloat(R.id.habit_name, "setAlpha", 1.0f)
        }

        val metaText = when {
            done && streak > 0 && sizeMode != DaeriWidgetSizeMode.COMPACT -> "done · ${streak}d"
            done -> "done"
            target > 1 -> "$progress/$target"
            streak > 0 -> "${streak}d"
            else -> ""
        }

        if (metaText.isNotEmpty()) {
            rv.setViewVisibility(R.id.habit_meta, View.VISIBLE)
            rv.setInt(R.id.habit_meta, "setBackgroundResource", palette.pillDrawable)
            rv.setTextViewText(R.id.habit_meta, metaText)
            rv.setTextColor(
                R.id.habit_meta,
                if (done) palette.sage else palette.textSecondary
            )
        } else {
            rv.setViewVisibility(R.id.habit_meta, View.GONE)
        }

        rv.setOnClickFillInIntent(R.id.habit_item_root, Intent())
        return rv
    }

    override fun getLoadingView(): RemoteViews? = null
    override fun getViewTypeCount(): Int = 1
    override fun getItemId(position: Int): Long = position.toLong()
    override fun hasStableIds(): Boolean = false
}
