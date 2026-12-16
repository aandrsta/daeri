package com.dimsseung.daeri

import android.appwidget.AppWidgetManager
import android.content.Context
import android.os.Bundle

enum class DaeriWidgetSizeMode(val key: String) {
    /** ~2x2 (narrow and short) */
    COMPACT("compact"),

    /** ~2x3 / 2x4 (narrow and tall) */
    TALL("tall"),

    /** ~4x2 / 3x2 (wide and short) */
    WIDE("wide"),

    /** ~4x3 / 4x4+ (wide and tall) */
    EXPANDED("expanded");

    companion object {
        fun fromKey(key: String?): DaeriWidgetSizeMode =
            entries.firstOrNull { it.key == key } ?: EXPANDED
    }
}

object DaeriWidgetSizing {
    private const val PREF_PREFIX = "size_mode_"

    fun resolveSizeMode(
        options: Bundle?,
        defaultWidthDp: Int = 250,
        defaultHeightDp: Int = 180
    ): DaeriWidgetSizeMode {
        val minW = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0) ?: 0
        val minH = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 0) ?: 0
        val w = if (minW > 0) minW else defaultWidthDp
        val h = if (minH > 0) minH else defaultHeightDp

        val isNarrow = w < 210
        val isShort = h < 170

        return when {
            isNarrow && isShort -> DaeriWidgetSizeMode.COMPACT
            isNarrow && !isShort -> DaeriWidgetSizeMode.TALL
            !isNarrow && isShort -> DaeriWidgetSizeMode.WIDE
            else -> DaeriWidgetSizeMode.EXPANDED
        }
    }

    fun resolveAndPersist(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        optionsOverride: Bundle? = null,
        defaultWidthDp: Int = 250,
        defaultHeightDp: Int = 180
    ): DaeriWidgetSizeMode {
        val options = optionsOverride ?: appWidgetManager.getAppWidgetOptions(appWidgetId)
        val mode = resolveSizeMode(options, defaultWidthDp, defaultHeightDp)
        DaeriWidgetStore.prefs(context)
            .edit()
            .putString("$PREF_PREFIX$appWidgetId", mode.key)
            .apply()
        return mode
    }

    fun getPersistedSizeMode(context: Context, appWidgetId: Int): DaeriWidgetSizeMode {
        val key = DaeriWidgetStore.prefs(context).getString("$PREF_PREFIX$appWidgetId", null)
        return DaeriWidgetSizeMode.fromKey(key)
    }

    fun clearSizeMode(context: Context, appWidgetId: Int) {
        DaeriWidgetStore.prefs(context).edit().remove("$PREF_PREFIX$appWidgetId").apply()
    }
}
