package com.fintrack.app.fintrack

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.widget.RemoteViews

class QuickAddWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId)
        }
    }

    private fun updateAppWidget(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int
    ) {
        val views = RemoteViews(context.packageName, R.layout.widget_quick_add)

        // Expense click: open with type=expense
        views.setOnClickPendingIntent(
            R.id.btn_expense,
            createQuickAddPendingIntent(context, "expense", 101)
        )

        // Income click: open with type=income
        views.setOnClickPendingIntent(
            R.id.btn_income,
            createQuickAddPendingIntent(context, "income", 102)
        )

        // Transfer click: open with type=transfer
        views.setOnClickPendingIntent(
            R.id.btn_transfer,
            createQuickAddPendingIntent(context, "transfer", 103)
        )

        appWidgetManager.updateAppWidget(appWidgetId, views)
    }

    private fun createQuickAddPendingIntent(
        context: Context,
        type: String,
        requestCode: Int
    ): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            action = Intent.ACTION_VIEW
            data = Uri.parse("fintrack://quick_add?type=$type")
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra("quick_add_type", type)
        }
        return PendingIntent.getActivity(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }
}
