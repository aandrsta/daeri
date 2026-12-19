package com.dimsseung.daeri

import android.app.Activity
import android.content.Intent
import android.media.ExifInterface
import android.net.Uri
import android.provider.MediaStore
import android.webkit.MimeTypeMap
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts.PickMultipleVisualMedia
import androidx.activity.result.contract.ActivityResultContracts.PickVisualMedia
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.text.SimpleDateFormat
import java.util.Locale
import kotlin.concurrent.thread

// Read the original URI before a picker cache copy loses the capture date.
class RollcallGallery(private val activity: Activity) : MethodChannel.MethodCallHandler {
    private val resolver get() = activity.contentResolver
    private var pending: MethodChannel.Result? = null
    private var limit = 1
    private var maxAge = 0L
    private val requestCode = 4729

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "pick") return result.notImplemented()
        if (pending != null) return result.error("busy", "Picker already open", null)
        limit = call.argument<Int>("limit") ?: 1
        maxAge = call.argument<Number>("maxAgeMs")!!.toLong()
        val request = PickVisualMediaRequest(PickVisualMedia.ImageOnly)
        try {
            val intent = if (limit == 1) PickVisualMedia().createIntent(activity, request)
                else PickMultipleVisualMedia(limit).createIntent(activity, request)
            pending = result
            activity.startActivityForResult(intent, requestCode)
        } catch (e: Exception) {
            pending = null
            result.error("picker", e.message, null)
        }
    }

    fun handleResult(code: Int, status: Int, data: Intent?): Boolean {
        if (code != requestCode) return false
        val result = pending ?: return true
        pending = null
        val uris = if (limit == 1) listOfNotNull(PickVisualMedia().parseResult(status, data))
            else PickMultipleVisualMedia(limit).parseResult(status, data).take(limit)
        val now = System.currentTimeMillis()
        val earliest = now - maxAge
        thread {
            val photos = uris.map { uri ->
                runCatching {
                    val date = dateTaken(uri) ?: return@runCatching null
                    if (date !in earliest..now) return@runCatching null
                    val ext = MimeTypeMap.getSingleton()
                        .getExtensionFromMimeType(resolver.getType(uri)) ?: "jpg"
                    val file = File.createTempFile("rollcall_", ".$ext", activity.cacheDir)
                    try {
                        checkNotNull(resolver.openInputStream(uri)).use { input ->
                            file.outputStream().use { input.copyTo(it) }
                        }
                        mapOf("path" to file.path, "date" to date)
                    } catch (e: Exception) {
                        file.delete()
                        throw e
                    }
                }.getOrNull()
            }
            activity.runOnUiThread { result.success(photos) }
        }
        return true
    }

    private fun dateTaken(uri: Uri): Long? {
        val column = MediaStore.Images.Media.DATE_TAKEN
        val taken = runCatching {
            resolver.query(uri, arrayOf(column), null, null, null)?.use {
                if (it.moveToFirst()) it.getLong(it.getColumnIndexOrThrow(column)) else null
            }
        }.getOrNull()
        if (taken != null && taken > 0) return taken
        val raw = resolver.openInputStream(uri)?.use {
            ExifInterface(it).getAttribute(ExifInterface.TAG_DATETIME_ORIGINAL)
        } ?: return null
        return SimpleDateFormat("yyyy:MM:dd HH:mm:ss", Locale.US).apply {
            isLenient = false
        }.parse(raw)?.time
    }
}
