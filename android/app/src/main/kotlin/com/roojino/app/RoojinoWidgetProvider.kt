package com.roojino.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

class RoojinoWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.roojino_widget)
            val usd = widgetData.getString("usd_price", null) ?: "-"
            val gold = widgetData.getString("geram18_price", null) ?: "-"
            val time = widgetData.getString("time_fa", null) ?: ""
            views.setTextViewText(R.id.widget_usd, "دلار: $usd")
            views.setTextViewText(R.id.widget_gold, "طلا ۱۸: $gold")
            views.setTextViewText(R.id.widget_time, time)

            val launch = context.packageManager.getLaunchIntentForPackage(context.packageName)
            if (launch != null) {
                val pi = PendingIntent.getActivity(
                    context, 0, launch,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                views.setOnClickPendingIntent(R.id.widget_root, pi)
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
