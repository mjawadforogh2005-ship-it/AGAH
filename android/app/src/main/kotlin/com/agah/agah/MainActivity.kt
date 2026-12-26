package com.agah.agah

import android.app.Activity
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val pickerId = 5476
    private data class Transfer(
        val saving: Boolean, val file: File, val limit: Long, val reply: MethodChannel.Result
    )
    private var pending: Transfer? = null
    private class TooLarge : Exception()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.agah.agah/documents")
            .setMethodCallHandler { call, reply ->
                if (call.method == "cache") {
                    reply.success(cacheDir.absolutePath)
                    return@setMethodCallHandler
                }
                if (call.method != "save" && call.method != "read") {
                    reply.notImplemented()
                    return@setMethodCallHandler
                }
                if (pending != null) {
                    reply.error("busy", "Picker is busy", null)
                    return@setMethodCallHandler
                }
                try {
                    val file = File(requireNotNull(call.argument<String>("path"))).canonicalFile
                    require(file.name == "transfer.agah" &&
                        file.parentFile?.parentFile == cacheDir.canonicalFile)
                    val saving = call.method == "save"
                    val intent = Intent(if (saving) Intent.ACTION_CREATE_DOCUMENT else Intent.ACTION_OPEN_DOCUMENT)
                    intent.addCategory(Intent.CATEGORY_OPENABLE)
                    intent.type = if (saving) "application/octet-stream" else "*/*"
                    if (saving) intent.putExtra(Intent.EXTRA_TITLE, call.argument<String>("name"))
                    pending = Transfer(saving, file, call.argument<Int>("limit")?.toLong() ?: 0L, reply)
                    startActivityForResult(intent, pickerId)
                } catch (_: Exception) {
                    pending = null
                    reply.error("picker", "Cannot open picker", null)
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != pickerId) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val item = pending ?: return
        pending = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            item.reply.success(false)
            return
        }
        Thread {
            try {
                if (item.saving) {
                    item.file.inputStream().use { input ->
                        requireNotNull(contentResolver.openOutputStream(uri, "wt")).use { out ->
                            input.copyTo(out)
                        }
                    }
                } else {
                    requireNotNull(contentResolver.openInputStream(uri)).use { input ->
                        item.file.outputStream().use { out ->
                            val buffer = ByteArray(65536)
                            var total = 0L
                            while (true) {
                                val count = input.read(buffer)
                                if (count == -1) break
                                total += count
                                if (total > item.limit) throw TooLarge()
                                out.write(buffer, 0, count)
                            }
                        }
                    }
                }
                runOnUiThread { item.reply.success(true) }
            } catch (e: Exception) {
                val code = if (e is TooLarge) "limit" else "storage"
                runOnUiThread { item.reply.error(code, "Transfer failed", null) }
            }
        }.start()
    }
}
