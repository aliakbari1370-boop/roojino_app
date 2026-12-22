package com.roojino.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(ctx: Context, i: Intent?) {
        try {
            val t = ctx.getSharedPreferences("roojino_bg", Context.MODE_PRIVATE).getString("token", "") ?: ""
            if (t.isEmpty()) return
            val s = Intent(ctx, AlertService::class.java)
            if (Build.VERSION.SDK_INT >= 26) ctx.startForegroundService(s) else ctx.startService(s)
        } catch (e: Throwable) {
        }
    }
}
