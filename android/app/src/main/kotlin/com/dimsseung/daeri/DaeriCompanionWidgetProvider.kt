package com.dimsseung.daeri

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject

class DaeriCompanionWidgetProvider : AppWidgetProvider() {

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
        fun refreshAllWidgets(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, DaeriCompanionWidgetProvider::class.java)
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
                DaeriWidgetSizeMode.COMPACT -> R.layout.widget_daeri_companion_compact
                DaeriWidgetSizeMode.WIDE -> R.layout.widget_daeri_companion_wide
                DaeriWidgetSizeMode.TALL, DaeriWidgetSizeMode.EXPANDED ->
                    R.layout.widget_daeri_companion_tall
            }
            val views = RemoteViews(context.packageName, layoutRes)

            val root = DaeriWidgetStore.loadJsonObject(context, DaeriWidgetStore.KEY_COMPANION)
            val plant = root?.optJSONObject("plant") ?: JSONObject()
            val quest = root?.optJSONObject("quest") ?: JSONObject()

            val speciesName = plant.optString("speciesName", "garden")
            val stageEmoji = plant.optString("stageEmoji", "🌱")
            val wateredToday = plant.optBoolean("wateredToday", false)
            val isWilted = plant.optBoolean("isWilted", false)
            val waterPoints = plant.optInt("waterPoints", 0)
            val harvestThreshold = plant.optInt("harvestThreshold", 30)
            val streak = plant.optInt("streak", 0)

            val plantStatusText = when {
                isWilted -> "wilted · water now"
                wateredToday -> "hydrated today"
                else -> "needs water"
            }
            val plantStatusColor = when {
                isWilted -> palette.accent
                wateredToday -> palette.sage
                else -> palette.accent
            }

            val heroLevel = quest.optInt("heroLevel", 1)
            val dKeys = quest.optInt("dungeonKeys", 0)
            val rKeys = quest.optInt("raidKeys", 0)
            val completedBounties = quest.optInt("completedBounties", 0)
            val totalBounties = quest.optInt("totalBounties", 3)
            val bounties = quest.optJSONArray("bounties") ?: JSONArray()

            // Theme surfaces
            views.setInt(R.id.comp_root, "setBackgroundResource", palette.bgDrawable)
            views.setInt(R.id.comp_plant_card, "setBackgroundResource", palette.cardDrawable)
            views.setInt(R.id.comp_quest_card, "setBackgroundResource", palette.cardDrawable)
            views.setTextColor(R.id.comp_plant_name, palette.textPrimary)
            views.setTextColor(R.id.comp_plant_status, plantStatusColor)
            views.setTextColor(R.id.comp_quest_keys, palette.textSecondary)

            views.setTextViewText(R.id.comp_plant_emoji, stageEmoji)
            views.setTextViewText(R.id.comp_plant_name, speciesName)
            views.setTextViewText(R.id.comp_plant_status, plantStatusText)

            if (sizeMode == DaeriWidgetSizeMode.COMPACT) {
                views.setTextColor(R.id.comp_quest_level, palette.textPrimary)
                views.setTextViewText(
                    R.id.comp_quest_level,
                    "lv.$heroLevel · $completedBounties/$totalBounties bounties"
                )
                views.setTextViewText(
                    R.id.comp_quest_keys,
                    "$dKeys d-key · $rKeys r-key"
                )
            } else {
                views.setTextColor(R.id.comp_plant_meta, palette.textSecondary)
                views.setTextViewText(
                    R.id.comp_plant_meta,
                    "$waterPoints/$harvestThreshold · ${streak}d"
                )
                views.setTextColor(R.id.comp_quest_level, palette.accent)
                views.setTextViewText(
                    R.id.comp_quest_level,
                    "lv.$heroLevel · $completedBounties/$totalBounties bounties"
                )
                views.setTextViewText(R.id.comp_quest_keys, "${dKeys}d · ${rKeys}r")

                val bountyIds = listOf(R.id.comp_bounty_1, R.id.comp_bounty_2, R.id.comp_bounty_3)
                for (i in bountyIds.indices) {
                    val viewId = bountyIds[i]
                    if (i < bounties.length()) {
                        val b = bounties.optJSONObject(i) ?: JSONObject()
                        val title = b.optString("title", "")
                        val prog = b.optInt("progress", 0)
                        val target = b.optInt("target", 1)
                        val done = b.optBoolean("done", false)
                        val claimed = b.optBoolean("claimed", false)
                        val suffix = when {
                            claimed -> "claimed"
                            done -> "ready"
                            else -> "$prog/$target"
                        }
                        views.setViewVisibility(viewId, View.VISIBLE)
                        views.setTextViewText(viewId, "$suffix · $title")
                        views.setTextColor(
                            viewId,
                            when {
                                claimed -> palette.textHint
                                done -> palette.sage
                                else -> palette.textPrimary
                            }
                        )
                    } else {
                        views.setViewVisibility(viewId, View.GONE)
                    }
                }
            }

            // Deep links: Plant panel -> /plant, Quest panel -> /quest
            val openPlantPi = DaeriWidgetStore.createOpenRouteIntent(
                context,
                appWidgetId * 50 + 1,
                "/plant"
            )
            val openQuestPi = DaeriWidgetStore.createOpenRouteIntent(
                context,
                appWidgetId * 50 + 2,
                "/quest"
            )
            views.setOnClickPendingIntent(R.id.comp_plant_card, openPlantPi)
            views.setOnClickPendingIntent(R.id.comp_quest_card, openQuestPi)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
