package com.example.mobile

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.Rect
import android.graphics.RectF
import android.view.View
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.net.HttpURLConnection
import java.net.URL
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.concurrent.Executors

/**
 * Widget nativo de inicio de CIN SEVEN:
 * - Si hay boletos comprados para HOY, muestra el boleto con código QR y acceso
 *   rápido a la pantalla de QR en grande + botones ‹ / › si hay varios boletos.
 * - Si no hay boletos para HOY, muestra un nuevo estreno / película en cartelera
 *   con su póster y acceso directo a Taquilla.
 */
class CinSevenWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (widgetId in appWidgetIds) {
            updateWidget(context, appWidgetManager, widgetId)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        val action = intent.action ?: return
        if (action == ACTION_PREV_TICKET || action == ACTION_NEXT_TICKET) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val current = prefs.getInt(KEY_ACTIVE_INDEX, 0)
            val next = if (action == ACTION_NEXT_TICKET) current + 1 else current - 1
            prefs.edit().putInt(KEY_ACTIVE_INDEX, next).apply()
            refreshAll(context)
        }
    }

    companion object {
        const val PREFS_NAME = "cinseven_home_widget"
        const val KEY_TICKETS_JSON = "tickets_json"
        const val KEY_FEATURED_JSON = "featured_json"
        const val KEY_POSTER_URL = "poster_url"
        const val KEY_ACTIVE_INDEX = "active_index"

        const val ACTION_PREV_TICKET = "com.example.mobile.WIDGET_PREV_TICKET"
        const val ACTION_NEXT_TICKET = "com.example.mobile.WIDGET_NEXT_TICKET"

        private val posterExecutor = Executors.newSingleThreadExecutor()

        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, CinSevenWidgetProvider::class.java),
            )
            if (ids.isEmpty()) return
            for (id in ids) {
                updateWidget(context, manager, id)
            }
        }

        fun cachePosterAsync(context: Context, posterUrl: String) {
            if (posterUrl.isBlank()) return
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val cacheFile = File(context.cacheDir, "cinseven_widget_poster.jpg")
            if (prefs.getString(KEY_POSTER_URL, "") == posterUrl && cacheFile.exists()) {
                return
            }
            posterExecutor.execute {
                try {
                    val conn = (URL(posterUrl).openConnection() as HttpURLConnection).apply {
                        connectTimeout = 7000
                        readTimeout = 7000
                        doInput = true
                    }
                    conn.connect()
                    if (conn.responseCode in 200..299) {
                        conn.inputStream.use { input ->
                            cacheFile.outputStream().use { output ->
                                input.copyTo(output)
                            }
                        }
                        prefs.edit().putString(KEY_POSTER_URL, posterUrl).apply()
                        refreshAll(context)
                    }
                    conn.disconnect()
                } catch (_: Exception) {
                }
            }
        }

        private fun todayKey(): String =
            SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())

        private fun updateWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int,
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val views = RemoteViews(context.packageName, R.layout.cinseven_widget)

            val today = todayKey()
            val allTickets = parseTickets(prefs.getString(KEY_TICKETS_JSON, null))
            val todayTickets = allTickets.filter { it.optString("date") == today }
            val futureCount = allTickets.count { it.optString("date") > today }

            if (todayTickets.isNotEmpty()) {
                bindTicketMode(context, prefs, views, todayTickets)
            } else {
                val featured = parseFeatured(prefs.getString(KEY_FEATURED_JSON, null))
                bindReleaseMode(context, views, featured, futureCount)
            }

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }

        private fun bindTicketMode(
            context: Context,
            prefs: android.content.SharedPreferences,
            views: RemoteViews,
            tickets: List<JSONObject>,
        ) {
            val rawIndex = prefs.getInt(KEY_ACTIVE_INDEX, 0)
            val safeIndex = ((rawIndex % tickets.size) + tickets.size) % tickets.size
            val ticket = tickets[safeIndex]

            val title = ticket.optString("title", "Función CIN SEVEN")
            val venueShort = ticket.optString("venueShort", "CIN SEVEN")
            val hall = ticket.optString("hall", "Sala")
            val time = ticket.optString("time", "")
            val date = ticket.optString("date", "")
            val code = ticket.optString("code", "CINSEVEN")
            val seats = ticket.optString("seats", "")
            val qrValue = ticket.optString("qrValue", "$code-$seats")

            views.setTextViewText(R.id.widget_kicker, "HOY EN CIN SEVEN")
            views.setTextViewText(R.id.widget_title, title)
            views.setTextViewText(R.id.widget_subtitle, "$venueShort · $hall · $time")
            views.setTextViewText(
                R.id.widget_details,
                if (seats.isNotBlank()) "Asientos: $seats · $code" else "Código: $code",
            )
            views.setTextViewText(R.id.widget_action_btn, "Mostrar QR")

            // Paginación si hay más de un boleto hoy
            if (tickets.size > 1) {
                views.setViewVisibility(R.id.widget_pager_controls, View.VISIBLE)
                views.setTextViewText(R.id.widget_counter, "${safeIndex + 1}/${tickets.size}")
                views.setOnClickPendingIntent(
                    R.id.widget_prev_btn,
                    broadcastIntent(context, ACTION_PREV_TICKET, 101),
                )
                views.setOnClickPendingIntent(
                    R.id.widget_next_btn,
                    broadcastIntent(context, ACTION_NEXT_TICKET, 102),
                )
            } else {
                views.setViewVisibility(R.id.widget_pager_controls, View.GONE)
            }

            // Mostrar QR y ocultar póster
            views.setViewVisibility(R.id.widget_qr_container, View.VISIBLE)
            views.setViewVisibility(R.id.widget_poster_image, View.GONE)
            views.setImageViewBitmap(
                R.id.widget_qr_image,
                CinSevenQrGenerator.renderBitmap(qrValue, 320),
            )
            views.setTextViewText(R.id.widget_qr_code_label, code)

            // Al tocar el QR, botón o tarjeta -> abrir vista rápida de QR en grande
            val qrIntent = Intent(context, TicketQrOverlayActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                putExtra(TicketQrOverlayActivity.EXTRA_CODE, code)
                putExtra(TicketQrOverlayActivity.EXTRA_TITLE, title)
                putExtra(TicketQrOverlayActivity.EXTRA_SUBTITLE, "$venueShort · $hall · $time")
                putExtra(TicketQrOverlayActivity.EXTRA_SEATS, seats)
                putExtra(TicketQrOverlayActivity.EXTRA_DATE, "Hoy ($date)")
                putExtra(TicketQrOverlayActivity.EXTRA_QR_VALUE, qrValue)
            }
            val qrPending = PendingIntent.getActivity(
                context,
                200 + safeIndex,
                qrIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_action_btn, qrPending)
            views.setOnClickPendingIntent(R.id.widget_qr_container, qrPending)
            views.setOnClickPendingIntent(R.id.widget_root, qrPending)
        }

        private fun bindReleaseMode(
            context: Context,
            views: RemoteViews,
            featured: JSONObject?,
            futureCount: Int,
        ) {
            val baseBadge = featured?.optString("badge", "NUEVO ESTRENO") ?: "CIN SEVEN"
            val badge = if (futureCount > 0) {
                "$baseBadge · $futureCount prox."
            } else {
                baseBadge
            }
            val title = featured?.optString("title", "Descubre los nuevos estrenos")
                ?: "Descubre los nuevos estrenos"
            val subtitle = featured?.optString("subtitle", "Sin boletos para hoy · Cartelera activa")
                ?: "Sin boletos para hoy · Cartelera activa"
            val overview = featured?.optString(
                "overview",
                "Abre CIN SEVEN para ver estrenos, tráilers y apartar tus butacas en 3D.",
            ) ?: "Abre CIN SEVEN para ver estrenos, tráilers y apartar tus butacas en 3D."

            views.setViewVisibility(R.id.widget_pager_controls, View.GONE)
            views.setTextViewText(R.id.widget_kicker, badge)
            views.setTextViewText(R.id.widget_title, title)
            views.setTextViewText(R.id.widget_subtitle, subtitle)
            views.setTextViewText(R.id.widget_details, overview)
            views.setTextViewText(R.id.widget_action_btn, "Ver en Taquilla")

            // Mostrar póster y ocultar QR
            views.setViewVisibility(R.id.widget_qr_container, View.GONE)
            views.setViewVisibility(R.id.widget_poster_image, View.VISIBLE)

            val posterFile = File(context.cacheDir, "cinseven_widget_poster.jpg")
            if (posterFile.exists()) {
                val raw = BitmapFactory.decodeFile(posterFile.absolutePath)
                if (raw != null) {
                    views.setImageViewBitmap(R.id.widget_poster_image, roundedBitmap(raw, 26f))
                } else {
                    views.setImageViewResource(R.id.widget_poster_image, R.mipmap.ic_launcher)
                }
            } else {
                views.setImageViewResource(R.id.widget_poster_image, R.mipmap.ic_launcher)
            }

            // Abrir la app directamente en la pestaña Taquilla
            val openApp = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                putExtra(MainActivity.EXTRA_OPEN_TAB, "taquilla")
            }
            val appPending = PendingIntent.getActivity(
                context,
                301,
                openApp,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_action_btn, appPending)
            views.setOnClickPendingIntent(R.id.widget_poster_image, appPending)
            views.setOnClickPendingIntent(R.id.widget_root, appPending)
        }

        private fun broadcastIntent(context: Context, action: String, reqCode: Int): PendingIntent {
            val intent = Intent(context, CinSevenWidgetProvider::class.java).apply {
                this.action = action
            }
            return PendingIntent.getBroadcast(
                context,
                reqCode,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }

        private fun parseTickets(raw: String?): List<JSONObject> {
            if (raw.isNullOrBlank()) return emptyList()
            return try {
                val arr = JSONArray(raw)
                List(arr.length()) { i -> arr.getJSONObject(i) }
            } catch (_: Exception) {
                emptyList()
            }
        }

        private fun parseFeatured(raw: String?): JSONObject? {
            if (raw.isNullOrBlank()) return null
            return try {
                JSONObject(raw)
            } catch (_: Exception) {
                null
            }
        }

        private fun roundedBitmap(source: Bitmap, radiusPx: Float): Bitmap {
            val targetW = 240
            val targetH = 330
            val scaled = Bitmap.createScaledBitmap(source, targetW, targetH, true)
            val output = Bitmap.createBitmap(targetW, targetH, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(output)
            val paint = Paint(Paint.ANTI_ALIAS_FLAG)
            val rect = Rect(0, 0, targetW, targetH)
            val rectF = RectF(rect)
            canvas.drawRoundRect(rectF, radiusPx, radiusPx, paint)
            paint.xfermode = PorterDuffXfermode(PorterDuff.Mode.SRC_IN)
            canvas.drawBitmap(scaled, rect, rect, paint)
            return output
        }
    }
}
