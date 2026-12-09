package com.example.mobile

import android.app.Activity
import android.content.Intent
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.view.Gravity
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView

/**
 * Pantalla rápida nativa de pase QR lanzada directamente desde el widget de inicio.
 * Sube el brillo temporalmente para facilitar el escaneo en la entrada de la sala.
 */
class TicketQrOverlayActivity : Activity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        // Subir brillo para escanear el código QR cómodamente
        val lp = window.attributes
        lp.screenBrightness = 0.92f
        window.attributes = lp
        window.statusBarColor = Color.parseColor("#0A090E")
        window.navigationBarColor = Color.parseColor("#0A090E")

        val code = intent.getStringExtra(EXTRA_CODE) ?: "CINSEVEN"
        val title = intent.getStringExtra(EXTRA_TITLE) ?: "Boleto CIN SEVEN"
        val subtitle = intent.getStringExtra(EXTRA_SUBTITLE) ?: ""
        val seats = intent.getStringExtra(EXTRA_SEATS) ?: ""
        val dateText = intent.getStringExtra(EXTRA_DATE) ?: ""
        val qrValue = intent.getStringExtra(EXTRA_QR_VALUE) ?: code

        val dp = resources.displayMetrics.density
        fun Int.dp() = (this * dp).toInt()

        val root = ScrollView(this).apply {
            setBackgroundColor(Color.parseColor("#0A090E"))
            isFillViewport = true
        }

        val container = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(24.dp(), 48.dp(), 24.dp(), 32.dp())
        }

        val kicker = TextView(this).apply {
            text = "CIN SEVEN · PASE DIGITAL"
            setTextColor(Color.parseColor("#FF4D5E"))
            textSize = 11f
            letterSpacing = 0.18f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
        }
        container.addView(kicker)

        val titleView = TextView(this).apply {
            text = title
            setTextColor(Color.WHITE)
            textSize = 24f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            setPadding(0, 10.dp(), 0, 6.dp())
        }
        container.addView(titleView)

        val metaView = TextView(this).apply {
            text = listOf(dateText, subtitle).filter { it.isNotBlank() }.joinToString(" · ")
            setTextColor(Color.parseColor("#FFB4BF"))
            textSize = 13f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
        }
        container.addView(metaView)

        if (seats.isNotBlank()) {
            val seatsPill = TextView(this).apply {
                text = "ASIENTOS: $seats"
                setTextColor(Color.WHITE)
                textSize = 12f
                typeface = Typeface.DEFAULT_BOLD
                setPadding(14.dp(), 6.dp(), 14.dp(), 6.dp())
                background = GradientDrawable().apply {
                    setColor(Color.parseColor("#33E12D39"))
                    setStroke(1.dp(), Color.parseColor("#88E12D39"))
                    cornerRadius = 20.dp().toFloat()
                }
            }
            val pillLp = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply {
                topMargin = 12.dp()
            }
            container.addView(seatsPill, pillLp)
        }

        // Tarjeta blanca con el código QR grande
        val qrCard = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setPadding(18.dp(), 18.dp(), 18.dp(), 14.dp())
            background = GradientDrawable().apply {
                setColor(Color.WHITE)
                cornerRadius = 20.dp().toFloat()
            }
        }
        val qrImage = ImageView(this).apply {
            setImageBitmap(CinSevenQrGenerator.renderBitmap(qrValue, 720))
            scaleType = ImageView.ScaleType.FIT_CENTER
        }
        qrCard.addView(qrImage, LinearLayout.LayoutParams(250.dp(), 250.dp()))

        val codeText = TextView(this).apply {
            text = code
            setTextColor(Color.parseColor("#17121D"))
            textSize = 16f
            letterSpacing = 0.14f
            typeface = Typeface.MONOSPACE
            gravity = Gravity.CENTER
            setPadding(0, 10.dp(), 0, 0)
        }
        qrCard.addView(codeText)

        val qrCardLp = LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.WRAP_CONTENT,
            LinearLayout.LayoutParams.WRAP_CONTENT,
        ).apply {
            topMargin = 24.dp()
            bottomMargin = 20.dp()
        }
        container.addView(qrCard, qrCardLp)

        val hint = TextView(this).apply {
            text = "Muestra este código al ingresar a tu sala."
            setTextColor(Color.parseColor("#ACA4B2"))
            textSize = 12f
            gravity = Gravity.CENTER
        }
        container.addView(hint)

        // Botones inferiores
        val btnRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
        }
        val btnRowLp = LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT,
            LinearLayout.LayoutParams.WRAP_CONTENT,
        ).apply {
            topMargin = 24.dp()
        }

        val openAppBtn = TextView(this).apply {
            text = "Abrir CIN SEVEN"
            setTextColor(Color.WHITE)
            textSize = 13f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            setPadding(18.dp(), 13.dp(), 18.dp(), 13.dp())
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#1D1A24"))
                setStroke(1.dp(), Color.parseColor("#44FFFFFF"))
                cornerRadius = 10.dp().toFloat()
            }
            setOnClickListener {
                val launch = Intent(this@TicketQrOverlayActivity, MainActivity::class.java).apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                    putExtra(MainActivity.EXTRA_OPEN_TAB, "my_cinema")
                }
                startActivity(launch)
                finish()
            }
        }
        val closeBtn = TextView(this).apply {
            text = "Cerrar"
            setTextColor(Color.WHITE)
            textSize = 13f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            setPadding(24.dp(), 13.dp(), 24.dp(), 13.dp())
            background = GradientDrawable(
                GradientDrawable.Orientation.LEFT_RIGHT,
                intArrayOf(Color.parseColor("#EF3449"), Color.parseColor("#A3162D")),
            ).apply {
                cornerRadius = 10.dp().toFloat()
            }
            setOnClickListener { finish() }
        }

        btnRow.addView(
            openAppBtn,
            LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).apply {
                marginEnd = 10.dp()
            },
        )
        btnRow.addView(
            closeBtn,
            LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f),
        )
        container.addView(btnRow, btnRowLp)

        root.addView(container)
        setContentView(root)
    }

    companion object {
        const val EXTRA_CODE = "ticket_code"
        const val EXTRA_TITLE = "ticket_title"
        const val EXTRA_SUBTITLE = "ticket_subtitle"
        const val EXTRA_SEATS = "ticket_seats"
        const val EXTRA_DATE = "ticket_date"
        const val EXTRA_QR_VALUE = "ticket_qr_value"
    }
}
