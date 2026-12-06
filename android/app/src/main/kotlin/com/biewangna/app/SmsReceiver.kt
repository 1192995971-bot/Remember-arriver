package com.biewangna.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Telephony

/**
 * 收到短信时把正文与发件人交给 Flutter 层解析。
 * 注意：本 App 只读取，不删除、不修改任何短信。
 */
class SmsReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Telephony.Sms.Intents.SMS_RECEIVED_ACTION) return
        val messages = Telephony.Sms.Intents.getMessagesFromIntent(intent) ?: return
        val body = messages.joinToString("") { it.messageBody ?: "" }
        val sender = messages.firstOrNull()?.displayOriginatingAddress ?: ""
        if (body.isNotBlank()) SmsPlugin.emit(body, sender)
    }
}
