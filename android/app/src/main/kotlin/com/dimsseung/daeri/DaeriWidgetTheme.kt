package com.dimsseung.daeri

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.Rect
import android.graphics.RectF
import android.media.ExifInterface
import android.graphics.Matrix
import org.json.JSONArray
import org.json.JSONObject
import java.io.File

data class DaeriWidgetPalette(
    val isDark: Boolean,
    val bgDrawable: Int,
    val cardDrawable: Int,
    val pillDrawable: Int,
    val accentPillDrawable: Int,
    val photoPlaceholderDrawable: Int,
    val dividerColor: Int,
    val textPrimary: Int,
    val textSecondary: Int,
    val textHint: Int,
    val accent: Int,
    val onAccent: Int,
    val sage: Int,
    val lavender: Int,
    val gold: Int,
)

object DaeriWidgetStore {
    const val PREFS_NAME = "daeri_home_widgets"
    const val KEY_THEME_MODE = "theme_mode"
    const val KEY_SCHEDULE = "payload_schedule"
    const val KEY_MEDIA = "payload_media"
    const val KEY_HABITS = "payload_habits"
    const val KEY_MEMORIES = "payload_memories"
    const val KEY_COMPANION = "payload_companion"
    const val KEY_PENDING_ACTIONS = "pending_actions"
    const val EXTRA_WIDGET_ROUTE = "daeri_widget_route"

    private val LIGHT_PALETTE = DaeriWidgetPalette(
        isDark = false,
        bgDrawable = R.drawable.widget_bg_light,
        cardDrawable = R.drawable.widget_item_bg_light,
        pillDrawable = R.drawable.widget_pill_bg_light,
        accentPillDrawable = R.drawable.widget_accent_pill_light,
        photoPlaceholderDrawable = R.drawable.widget_photo_placeholder_light,
        dividerColor = Color.parseColor("#F0E6F0"),
        textPrimary = Color.parseColor("#3D2B3D"),
        textSecondary = Color.parseColor("#7A5C7A"),
        textHint = Color.parseColor("#B89BB8"),
        accent = Color.parseColor("#D98FA0"),
        onAccent = Color.WHITE,
        sage = Color.parseColor("#7FAF83"),
        lavender = Color.parseColor("#9B85CC"),
        gold = Color.parseColor("#8C6214"),
    )

    private val DARK_PALETTE = DaeriWidgetPalette(
        isDark = true,
        bgDrawable = R.drawable.widget_bg_dark,
        cardDrawable = R.drawable.widget_item_bg_dark,
        pillDrawable = R.drawable.widget_pill_bg_dark,
        accentPillDrawable = R.drawable.widget_accent_pill_dark,
        photoPlaceholderDrawable = R.drawable.widget_photo_placeholder_dark,
        dividerColor = Color.parseColor("#4B3556"),
        textPrimary = Color.parseColor("#F7EFFA"),
        textSecondary = Color.parseColor("#C9B3D6"),
        textHint = Color.parseColor("#9E87AE"),
        accent = Color.parseColor("#F4B6C4"),
        onAccent = Color.parseColor("#1F1524"),
        sage = Color.parseColor("#B6D8B9"),
        lavender = Color.parseColor("#D5C4F2"),
        gold = Color.parseColor("#F6D365"),
    )

    fun prefs(context: Context) =
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun getThemeMode(context: Context): String {
        return prefs(context).getString(KEY_THEME_MODE, "light") ?: "light"
    }

    fun isDarkTheme(context: Context): Boolean {
        return when (getThemeMode(context)) {
            "dark" -> true
            "light" -> false
            else -> {
                val nightMask =
                    context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK
                nightMask == Configuration.UI_MODE_NIGHT_YES
            }
        }
    }

    fun palette(context: Context): DaeriWidgetPalette {
        return if (isDarkTheme(context)) DARK_PALETTE else LIGHT_PALETTE
    }

    fun saveAllPayloads(context: Context, unifiedJson: String) {
        try {
            val root = JSONObject(unifiedJson)
            val editor = prefs(context).edit()
            val themeMode = root.optString("themeMode", "")
            if (themeMode.isNotEmpty()) {
                editor.putString(KEY_THEME_MODE, themeMode)
            }
            root.optJSONObject("schedule")?.let {
                editor.putString(KEY_SCHEDULE, it.toString())
                // Mirror into legacy schedule prefs so existing code stays in sync
                DaeriScheduleWidgetProvider.savePayload(context, it.toString())
            }
            root.optJSONObject("media")?.let {
                editor.putString(KEY_MEDIA, it.toString())
            }
            root.optJSONObject("habits")?.let {
                editor.putString(KEY_HABITS, it.toString())
            }
            root.optJSONObject("memories")?.let {
                editor.putString(KEY_MEMORIES, it.toString())
            }
            root.optJSONObject("companion")?.let {
                editor.putString(KEY_COMPANION, it.toString())
            }
            editor.apply()
        } catch (_: Exception) {
            // Ignore malformed payload
        }
    }

    fun saveThemeMode(context: Context, themeMode: String) {
        prefs(context).edit().putString(KEY_THEME_MODE, themeMode).apply()
    }

    fun loadJsonObject(context: Context, key: String): JSONObject? {
        val raw = prefs(context).getString(key, null) ?: return null
        return try {
            JSONObject(raw)
        } catch (_: Exception) {
            null
        }
    }

    fun saveJsonObject(context: Context, key: String, obj: JSONObject) {
        prefs(context).edit().putString(key, obj.toString()).apply()
    }

    fun enqueuePendingAction(context: Context, type: String, id: String, delta: Int = 1) {
        val raw = prefs(context).getString(KEY_PENDING_ACTIONS, null)
        val arr = try {
            if (raw != null) JSONArray(raw) else JSONArray()
        } catch (_: Exception) {
            JSONArray()
        }
        val entry = JSONObject().apply {
            put("type", type)
            put("id", id)
            put("delta", delta)
        }
        arr.put(entry)
        prefs(context).edit().putString(KEY_PENDING_ACTIONS, arr.toString()).apply()
    }

    fun consumePendingActionsJson(context: Context): String {
        val sp = prefs(context)
        val raw = sp.getString(KEY_PENDING_ACTIONS, "[]") ?: "[]"
        sp.edit().remove(KEY_PENDING_ACTIONS).apply()
        return raw
    }

    fun refreshAllWidgets(context: Context) {
        DaeriScheduleWidgetProvider.refreshAllWidgets(context)
        DaeriMediaWidgetProvider.refreshAllWidgets(context)
        DaeriHabitsWidgetProvider.refreshAllWidgets(context)
        DaeriMemoryWidgetProvider.refreshAllWidgets(context)
        DaeriCompanionWidgetProvider.refreshAllWidgets(context)
    }

    fun createOpenRouteIntent(
        context: Context,
        requestCode: Int,
        route: String
    ): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_CLEAR_TOP or
                Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra(EXTRA_WIDGET_ROUTE, route)
        }
        return PendingIntent.getActivity(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    fun decodeRoundedBitmap(
        path: String,
        targetWidthPx: Int,
        targetHeightPx: Int,
        cornerRadiusPx: Float = 20f
    ): Bitmap? {
        if (path.isBlank()) return null
        val file = File(path)
        if (!file.exists() || !file.isFile) return null
        return try {
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeFile(path, bounds)
            if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return null

            var inSample = 1
            while ((bounds.outWidth / inSample) > targetWidthPx * 2 &&
                (bounds.outHeight / inSample) > targetHeightPx * 2
            ) {
                inSample *= 2
            }

            val opts = BitmapFactory.Options().apply {
                inSampleSize = inSample
                inPreferredConfig = Bitmap.Config.RGB_565
            }
            var decoded = BitmapFactory.decodeFile(path, opts) ?: return null

            // Respect EXIF rotation for camera photos
            val rotation = readExifRotation(path)
            if (rotation != 0) {
                val matrix = Matrix().apply { postRotate(rotation.toFloat()) }
                val rotated = Bitmap.createBitmap(
                    decoded,
                    0,
                    0,
                    decoded.width,
                    decoded.height,
                    matrix,
                    true
                )
                if (rotated != decoded) decoded.recycle()
                decoded = rotated
            }

            val cropped = centerCropScale(decoded, targetWidthPx, targetHeightPx)
            if (cropped != decoded) decoded.recycle()

            val rounded = roundCorners(cropped, cornerRadiusPx)
            if (rounded != cropped) cropped.recycle()
            rounded
        } catch (_: Throwable) {
            null
        }
    }

    private fun readExifRotation(path: String): Int {
        return try {
            val exif = ExifInterface(path)
            when (exif.getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL)) {
                ExifInterface.ORIENTATION_ROTATE_90 -> 90
                ExifInterface.ORIENTATION_ROTATE_180 -> 180
                ExifInterface.ORIENTATION_ROTATE_270 -> 270
                else -> 0
            }
        } catch (_: Exception) {
            0
        }
    }

    private fun centerCropScale(src: Bitmap, dstW: Int, dstH: Int): Bitmap {
        val srcRatio = src.width.toFloat() / src.height.toFloat()
        val dstRatio = dstW.toFloat() / dstH.toFloat()
        val cropW: Int
        val cropH: Int
        val x: Int
        val y: Int
        if (srcRatio > dstRatio) {
            cropH = src.height
            cropW = (src.height * dstRatio).toInt().coerceAtMost(src.width)
            x = ((src.width - cropW) / 2).coerceAtLeast(0)
            y = 0
        } else {
            cropW = src.width
            cropH = (src.width / dstRatio).toInt().coerceAtMost(src.height)
            x = 0
            y = ((src.height - cropH) / 2).coerceAtLeast(0)
        }
        val out = Bitmap.createBitmap(dstW, dstH, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(out)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
        canvas.drawBitmap(
            src,
            Rect(x, y, x + cropW, y + cropH),
            Rect(0, 0, dstW, dstH),
            paint
        )
        return out
    }

    private fun roundCorners(src: Bitmap, radiusPx: Float): Bitmap {
        val out = Bitmap.createBitmap(src.width, src.height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(out)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        val rect = Rect(0, 0, src.width, src.height)
        val rectF = RectF(rect)
        canvas.drawRoundRect(rectF, radiusPx, radiusPx, paint)
        paint.xfermode = PorterDuffXfermode(PorterDuff.Mode.SRC_IN)
        canvas.drawBitmap(src, rect, rect, paint)
        return out
    }
}
