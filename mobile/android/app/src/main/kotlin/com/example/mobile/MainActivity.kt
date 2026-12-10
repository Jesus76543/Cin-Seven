package com.example.mobile

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var widgetChannel: MethodChannel? = null
    private var pendingTab: String? = null
    private var pendingQrResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        pendingTab = intent?.getStringExtra(EXTRA_OPEN_TAB)

        widgetChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL_NAME,
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "updateWidget" -> {
                        val ticketsJson = call.argument<String>("ticketsJson") ?: "[]"
                        val featuredJson = call.argument<String>("featuredJson") ?: ""
                        val posterUrl = call.argument<String>("posterUrl") ?: ""

                        val prefs = getSharedPreferences(
                            CinSevenWidgetProvider.PREFS_NAME,
                            Context.MODE_PRIVATE,
                        )
                        prefs.edit()
                            .putString(CinSevenWidgetProvider.KEY_TICKETS_JSON, ticketsJson)
                            .putString(CinSevenWidgetProvider.KEY_FEATURED_JSON, featuredJson)
                            .putInt(CinSevenWidgetProvider.KEY_ACTIVE_INDEX, 0)
                            .apply()

                        if (posterUrl.isNotBlank()) {
                            CinSevenWidgetProvider.cachePosterAsync(applicationContext, posterUrl)
                        }
                        CinSevenWidgetProvider.refreshAll(applicationContext)
                        result.success(true)
                    }

                    "pinWidget" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            val manager = AppWidgetManager.getInstance(this)
                            val provider = ComponentName(this, CinSevenWidgetProvider::class.java)
                            if (manager.isRequestPinAppWidgetSupported) {
                                val preview = android.widget.RemoteViews(
                                    packageName,
                                    R.layout.cinseven_widget_preview,
                                )
                                val extras = android.os.Bundle().apply {
                                    putParcelable(
                                        AppWidgetManager.EXTRA_APPWIDGET_PREVIEW,
                                        preview,
                                    )
                                }
                                val pinned = manager.requestPinAppWidget(provider, extras, null)
                                result.success(pinned)
                            } else {
                                result.success(false)
                            }
                        } else {
                            result.success(false)
                        }
                    }

                    "consumeInitialTab" -> {
                        val tab = pendingTab
                        pendingTab = null
                        result.success(tab)
                    }

                    else -> result.notImplemented()
                }
            }
        }

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            GYRO_CHANNEL_NAME,
        ).setStreamHandler(object : EventChannel.StreamHandler {
            private var sensorManager: SensorManager? = null
            private var listener: SensorEventListener? = null

            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                val manager = getSystemService(Context.SENSOR_SERVICE) as? SensorManager
                val gyro = manager?.getDefaultSensor(Sensor.TYPE_GYROSCOPE)
                if (manager == null || gyro == null || events == null) {
                    events?.endOfStream()
                    return
                }
                sensorManager = manager
                val sensorListener = object : SensorEventListener {
                    override fun onSensorChanged(event: SensorEvent) {
                        events.success(
                            listOf(
                                event.values[0].toDouble(),
                                event.values[1].toDouble(),
                                event.values[2].toDouble(),
                            ),
                        )
                    }

                    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
                }
                listener = sensorListener
                manager.registerListener(sensorListener, gyro, SensorManager.SENSOR_DELAY_GAME)
            }

            override fun onCancel(arguments: Any?) {
                listener?.let { sensorManager?.unregisterListener(it) }
                listener = null
                sensorManager = null
            }
        })

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            QR_SCANNER_CHANNEL_NAME,
        ).setMethodCallHandler { call, result ->
            if (call.method == "scanQr") {
                if (pendingQrResult != null) {
                    result.error("BUSY", "El escáner ya está abierto.", null)
                    return@setMethodCallHandler
                }
                pendingQrResult = result
                val intent = Intent(this, QrScannerActivity::class.java)
                @Suppress("DEPRECATION")
                startActivityForResult(intent, REQ_QR_SCAN)
            } else {
                result.notImplemented()
            }
        }
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == REQ_QR_SCAN) {
            val result = pendingQrResult
            pendingQrResult = null
            if (result != null) {
                if (resultCode == Activity.RESULT_OK) {
                    val code = data?.getStringExtra(QrScannerActivity.EXTRA_QR_CODE)
                    result.success(code)
                } else {
                    val err = data?.getStringExtra(QrScannerActivity.EXTRA_ERROR)
                    if (err == "permission_denied") {
                        result.error(
                            "PERMISSION_DENIED",
                            "Se requiere permiso de cámara para escanear códigos QR.",
                            null,
                        )
                    } else {
                        result.success(null)
                    }
                }
            }
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val tab = intent.getStringExtra(EXTRA_OPEN_TAB)
        if (!tab.isNullOrBlank()) {
            pendingTab = tab
            widgetChannel?.invokeMethod("openTab", tab)
        }
    }

    companion object {
        const val CHANNEL_NAME = "com.cinseven/home_widget"
        const val GYRO_CHANNEL_NAME = "com.cinseven/gyroscope"
        const val QR_SCANNER_CHANNEL_NAME = "com.cinseven/qr_scanner"
        const val EXTRA_OPEN_TAB = "open_tab"
        private const val REQ_QR_SCAN = 7041
    }
}
