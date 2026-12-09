package com.example.mobile

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint

/**
 * Generador QR determinístico 25x25 idéntico a DemoQrPainter en Flutter,
 * para mostrar exactamente el mismo código QR en el widget y en la vista rápida.
 */
object CinSevenQrGenerator {
    private const val MATRIX_SIZE = 25

    fun generateMatrix(value: String): Array<BooleanArray> {
        val source = if (value.isEmpty()) "CINSEVEN" else value
        var seed = 17L
        for (ch in source) {
            seed = ((seed * 31L) + ch.code.toLong()) and 0xFFFFFFFFL
        }

        val matrix = Array(MATRIX_SIZE) { BooleanArray(MATRIX_SIZE) }
        val reserved = Array(MATRIX_SIZE) { BooleanArray(MATRIX_SIZE) }

        fun finder(top: Int, left: Int) {
            for (y in -1..7) {
                for (x in -1..7) {
                    val row = top + y
                    val col = left + x
                    if (row < 0 || col < 0 || row >= MATRIX_SIZE || col >= MATRIX_SIZE) continue
                    reserved[row][col] = true
                    matrix[row][col] = y in 0..6 &&
                        x in 0..6 &&
                        (y == 0 || y == 6 || x == 0 || x == 6 || (x in 2..4 && y in 2..4))
                }
            }
        }

        finder(1, 1)
        finder(1, MATRIX_SIZE - 8)
        finder(MATRIX_SIZE - 8, 1)

        for (index in 9 until MATRIX_SIZE - 9) {
            reserved[7][index] = true
            reserved[index][7] = true
            matrix[7][index] = index % 2 == 0
            matrix[index][7] = index % 2 == 0
        }

        for (col in MATRIX_SIZE - 1 downTo 0) {
            for (row in MATRIX_SIZE - 1 downTo 0) {
                if (!reserved[row][col]) {
                    seed = seed xor ((seed shl 13) and 0xFFFFFFFFL)
                    seed = seed xor (seed ushr 17)
                    seed = seed xor ((seed shl 5) and 0xFFFFFFFFL)
                    matrix[row][col] = (seed and 1L) == 1L
                }
            }
        }
        return matrix
    }

    fun renderBitmap(value: String, sizePx: Int = 540): Bitmap {
        val matrix = generateMatrix(value)
        val bitmap = Bitmap.createBitmap(sizePx, sizePx, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        canvas.drawColor(Color.WHITE)

        val gridSize = 27f
        val moduleSize = sizePx / gridSize
        val paint = Paint().apply {
            color = Color.parseColor("#17121D")
            style = Paint.Style.FILL
            isAntiAlias = false
        }

        for (y in 0 until MATRIX_SIZE) {
            for (x in 0 until MATRIX_SIZE) {
                if (matrix[y][x]) {
                    val left = (x + 1) * moduleSize
                    val top = (y + 1) * moduleSize
                    canvas.drawRect(
                        left,
                        top,
                        left + moduleSize + 0.5f,
                        top + moduleSize + 0.5f,
                        paint,
                    )
                }
            }
        }
        return bitmap
    }
}
