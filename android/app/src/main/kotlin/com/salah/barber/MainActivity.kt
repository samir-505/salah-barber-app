package com.salah.barber

import android.app.Activity
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.BufferedReader
import java.io.InputStreamReader

class MainActivity : FlutterActivity() {
    private val channelName = "com.salah.barber/native"
    private val reqCreateBackup = 4001
    private val reqPickBackup = 4002

    private var pendingResult: MethodChannel.Result? = null
    private var pendingBackupJson: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "shareText" -> {
                        val text = call.argument<String>("text") ?: ""
                        val sendIntent = Intent(Intent.ACTION_SEND).apply {
                            type = "text/plain"
                            putExtra(Intent.EXTRA_TEXT, text)
                        }
                        val chooser = Intent.createChooser(sendIntent, "مشاركة عبر")
                        startActivity(chooser)
                        result.success(true)
                    }
                    "saveBackupFile" -> {
                        if (pendingResult != null) {
                            result.error("BUSY", "يوجد طلب ملف قيد التنفيذ", null)
                            return@setMethodCallHandler
                        }
                        val json = call.argument<String>("json") ?: ""
                        val fileName = call.argument<String>("fileName") ?: "salah_barber_backup.json"
                        pendingResult = result
                        pendingBackupJson = json
                        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "application/json"
                            putExtra(Intent.EXTRA_TITLE, fileName)
                        }
                        startActivityForResult(intent, reqCreateBackup)
                    }
                    "pickBackupFile" -> {
                        if (pendingResult != null) {
                            result.error("BUSY", "يوجد طلب ملف قيد التنفيذ", null)
                            return@setMethodCallHandler
                        }
                        pendingResult = result
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "*/*"
                        }
                        startActivityForResult(intent, reqPickBackup)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == reqCreateBackup) {
            val res = pendingResult
            val json = pendingBackupJson
            pendingResult = null
            pendingBackupJson = null
            if (resultCode == Activity.RESULT_OK && data?.data != null && json != null) {
                try {
                    contentResolver.openOutputStream(data.data!!)?.use { out ->
                        out.write(json.toByteArray(Charsets.UTF_8))
                    }
                    res?.success(true)
                } catch (e: Exception) {
                    res?.error("WRITE_ERROR", e.message, null)
                }
            } else {
                res?.success(false)
            }
        } else if (requestCode == reqPickBackup) {
            val res = pendingResult
            pendingResult = null
            if (resultCode == Activity.RESULT_OK && data?.data != null) {
                try {
                    val sb = StringBuilder()
                    contentResolver.openInputStream(data.data!!)?.use { input ->
                        BufferedReader(InputStreamReader(input, Charsets.UTF_8)).use { reader ->
                            var line: String? = reader.readLine()
                            while (line != null) {
                                sb.append(line).append('\n')
                                line = reader.readLine()
                            }
                        }
                    }
                    res?.success(sb.toString())
                } catch (e: Exception) {
                    res?.error("READ_ERROR", e.message, null)
                }
            } else {
                res?.success(null)
            }
        }
    }
}
