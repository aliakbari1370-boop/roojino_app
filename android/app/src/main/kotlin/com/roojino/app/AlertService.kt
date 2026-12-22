package com.roojino.app

import android.app.*
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.RingtoneManager
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL

class AlertService : Service() {
    @Volatile private var running = false
    private var worker: Thread? = null

    override fun onBind(i: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        try {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (Build.VERSION.SDK_INT >= 26) {
                nm.createNotificationChannel(NotificationChannel("roojino_bg", "اتصال هشدارها", NotificationManager.IMPORTANCE_MIN))
                val ch = NotificationChannel("roojino_alarm_v1", "هشدار قیمت", NotificationManager.IMPORTANCE_HIGH)
                ch.setSound(RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM),
                    AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ALARM).build())
                ch.enableVibration(true)
                nm.createNotificationChannel(ch)
            }
            val open = PendingIntent.getActivity(this, 0, Intent(this, MainActivity::class.java),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
            val n = NotificationCompat.Builder(this, "roojino_bg")
                .setSmallIcon(applicationInfo.icon).setContentTitle("روژینو")
                .setContentText("پایش هشدارهای قیمت فعال است").setContentIntent(open)
                .setOngoing(true).setPriority(NotificationCompat.PRIORITY_MIN).build()
            if (Build.VERSION.SDK_INT >= 34) startForeground(7001, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
            else startForeground(7001, n)
        } catch (e: Throwable) {
            stopSelf(); return START_NOT_STICKY
        }
        if (!running) {
            running = true
            worker = Thread { loop() }.also { it.isDaemon = true; it.start() }
        }
        return START_STICKY
    }

    private fun loop() {
        val sp = getSharedPreferences("roojino_bg", Context.MODE_PRIVATE)
        while (running) {
            try {
                val token = sp.getString("token", "") ?: ""
                if (token.isEmpty()) { running = false; stopSelf(); return }
                val base = sp.getString("base", "https://roojino.com") ?: "https://roojino.com"
                val c = URL("$base/api/v2/inbox").openConnection() as HttpURLConnection
                c.connectTimeout = 10000; c.readTimeout = 15000
                c.setRequestProperty("Authorization", "Bearer $token")
                c.setRequestProperty("Accept", "application/json")
                val code = c.responseCode
                if (code == 401) { sp.edit().remove("token").apply(); running = false; stopSelf(); return }
                if (code == 200) handle(sp, c.inputStream.bufferedReader().readText())
                c.disconnect()
            } catch (e: Throwable) {
            }
            try { Thread.sleep(30000) } catch (e: InterruptedException) { return }
        }
    }

    private fun handle(sp: android.content.SharedPreferences, body: String) {
        val arr = JSONObject(body).optJSONArray("data") ?: return
        val first = !sp.contains("seen")
        val seen = sp.getLong("seen", 0)
        var max = seen
        val fresh = ArrayList<JSONObject>()
        for (i in 0 until arr.length()) {
            val o = arr.optJSONObject(i) ?: continue
            val id = o.optLong("id")
            if (id > max) max = id
            val t = o.optString("type")
            if (id > seen && o.isNull("read_at_iso") && (t == "alert" || t == "portfolio")) fresh.add(o)
        }
        sp.edit().putLong("seen", max).apply()
        if (first) return
        fresh.sortBy { it.optLong("id") }
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val open = PendingIntent.getActivity(this, 1, Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        for (o in fresh.take(3)) {
            val title = if (o.optString("type") == "portfolio") "هدف سبد" else "هشدار قیمت"
            val text = o.optString("text")
            val n = NotificationCompat.Builder(this, "roojino_alarm_v1")
                .setSmallIcon(applicationInfo.icon).setContentTitle(title).setContentText(text)
                .setStyle(NotificationCompat.BigTextStyle().bigText(text))
                .setPriority(NotificationCompat.PRIORITY_HIGH).setCategory(NotificationCompat.CATEGORY_ALARM)
                .setSound(RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM))
                .setVibrate(longArrayOf(0, 500, 300, 500)).setAutoCancel(true).setContentIntent(open).build()
            nm.notify((o.optLong("id") % 1000000).toInt() + 10000, n)
        }
    }

    override fun onDestroy() { running = false; worker?.interrupt(); super.onDestroy() }
}
