package com.biewangna.app

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.provider.Telephony
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Android 原生桥：实时短信事件 + 历史短信批量读取。 */
class SmsPlugin(private val context: Context) :
    MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    companion object {
        private var sink: EventChannel.EventSink? = null

        fun register(engine: FlutterEngine, context: Context) {
            val messenger = engine.dartExecutor.binaryMessenger
            MethodChannel(messenger, "biewangna/sms")
                .setMethodCallHandler(SmsPlugin(context))
            EventChannel(messenger, "biewangna/sms_stream")
                .setStreamHandler(SmsPlugin(context))
        }

        fun emit(body: String, sender: String) {
            sink?.success(mapOf("body" to body, "sender" to sender))
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "queryRecentSms" -> result.success(queryRecent(call.argument<Int>("limit") ?: 100))
            else -> result.notImplemented()
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        sink = events
    }

    override fun onCancel(arguments: Any?) {
        sink = null
    }

    private fun queryRecent(limit: Int): List<String> {
        val granted = context.checkCallingOrSelfPermission(
            Manifest.permission.READ_SMS
        ) == PackageManager.PERMISSION_GRANTED
        if (!granted) return emptyList()

        val messages = mutableListOf<String>()
        val projection = arrayOf(Telephony.Sms.BODY, Telephony.Sms.DATE)
        val sortOrder = "${Telephony.Sms.DATE} DESC LIMIT $limit"
        val cursor = context.contentResolver.query(
            Telephony.Sms.CONTENT_URI,
            projection,
            null,
            null,
            sortOrder
        ) ?: return messages

        cursor.use {
            val bodyIndex = it.getColumnIndex(Telephony.Sms.BODY)
            while (it.moveToNext()) {
                if (bodyIndex < 0) continue
                val body = it.getString(bodyIndex)
                if (!body.isNullOrBlank()) messages.add(body)
            }
        }
        return messages
    }
}
