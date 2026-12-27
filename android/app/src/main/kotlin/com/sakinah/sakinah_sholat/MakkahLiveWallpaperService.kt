package com.sakinah.sakinah_sholat

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Shader
import android.os.Handler
import android.os.Looper
import android.service.wallpaper.WallpaperService
import android.view.SurfaceHolder
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import kotlin.math.cos
import kotlin.math.sin

class MakkahLiveWallpaperService : WallpaperService() {
    override fun onCreateEngine(): Engine = MakkahEngine()

    inner class MakkahEngine : Engine() {
        private val handler = Handler(Looper.getMainLooper())
        private var visible = false
        private var frameTick = 0L
        private var bgBitmap: Bitmap? = null

        private val drawRunner = Runnable { drawFrame() }

        override fun onVisibilityChanged(visible: Boolean) {
            this.visible = visible
            if (visible) {
                if (bgBitmap == null) {
                    bgBitmap = BitmapFactory.decodeResource(resources, R.drawable.makkah_live)
                }
                handler.post(drawRunner)
            } else {
                handler.removeCallbacks(drawRunner)
            }
        }

        override fun onSurfaceDestroyed(holder: SurfaceHolder) {
            super.onSurfaceDestroyed(holder)
            visible = false
            handler.removeCallbacks(drawRunner)
        }

        override fun onDestroy() {
            super.onDestroy()
            handler.removeCallbacks(drawRunner)
            bgBitmap?.recycle()
            bgBitmap = null
        }

        private fun drawFrame() {
            val holder = surfaceHolder
            var canvas: Canvas? = null
            try {
                canvas = holder.lockCanvas()
                if (canvas != null) {
                    renderMakkahScene(canvas)
                }
            } catch (_: Exception) {
                // Ignore transient surface lock errors
            } finally {
                if (canvas != null) {
                    try {
                        holder.unlockCanvasAndPost(canvas)
                    } catch (_: Exception) {}
                }
            }
            frameTick++
            handler.removeCallbacks(drawRunner)
            if (visible) {
                handler.postDelayed(drawRunner, 66) // ~15 FPS battery-friendly ambient animation
            }
        }

        private fun renderMakkahScene(canvas: Canvas) {
            val w = canvas.width.toFloat()
            val h = canvas.height.toFloat()
            val t = frameTick * 0.045

            // 1. Draw Masjidil Haram Ka'bah backdrop with subtle living breathing zoom
            val bmp = bgBitmap
            if (bmp != null && !bmp.isRecycled) {
                val scaleBreath = 1.02f + (sin(t * 0.35).toFloat() * 0.02f)
                val imgRatio = bmp.width.toFloat() / bmp.height.toFloat()
                val screenRatio = w / h
                val drawW: Float
                val drawH: Float
                if (imgRatio > screenRatio) {
                    drawH = h * scaleBreath
                    drawW = drawH * imgRatio
                } else {
                    drawW = w * scaleBreath
                    drawH = drawW / imgRatio
                }
                val left = ((w - drawW) / 2f).toInt()
                val top = ((h - drawH) / 2f).toInt()
                val dst = Rect(left, top, (left + drawW).toInt(), (top + drawH).toInt())
                canvas.drawBitmap(bmp, null, dst, Paint(Paint.FILTER_BITMAP_FLAG))
            } else {
                canvas.drawColor(Color.parseColor("#06161F"))
            }

            // 2. Top & bottom atmospheric vignette so text stays readable while Ka'bah glows clearly
            val scrimPaint = Paint()
            scrimPaint.shader = LinearGradient(
                0f, 0f, 0f, h,
                intArrayOf(
                    Color.argb(190, 4, 15, 22),
                    Color.argb(70, 4, 15, 22),
                    Color.argb(25, 4, 15, 22),
                    Color.argb(215, 4, 15, 22)
                ),
                floatArrayOf(0f, 0.36f, 0.68f, 1f),
                Shader.TileMode.CLAMP
            )
            canvas.drawRect(0f, 0f, w, h, scrimPaint)

            // 3. Gently twinkling starry sky & golden lantern particles
            val starPaint = Paint(Paint.ANTI_ALIAS_FLAG)
            for (i in 0 until 24) {
                val px = ((i * 197 + 43) % 100) / 100f * w
                val py = ((i * 113 + 19) % 42) / 100f * h
                val alpha = (90 + (sin(t + i * 0.7) * 85)).toInt().coerceIn(20, 210)
                val radius = (2.0f + (i % 3) * 1.1f) * (w / 1080f)
                starPaint.color = Color.argb(alpha, 247, 216, 139)
                canvas.drawCircle(px + (cos(t * 0.4 + i) * 3f).toFloat(), py, radius, starPaint)
            }

            // 4. Read synced quote & schedule from SharedPreferences
            val prefs = applicationContext.getSharedPreferences("sakinah_live_wp", Context.MODE_PRIVATE)
            val city = prefs.getString("city", "Jakarta") ?: "Jakarta"
            val quoteText = prefs.getString(
                "quoteTranslation",
                "Ingatlah, hanya dengan mengingat Allah hati menjadi tenteram."
            ) ?: ""
            val quoteRef = prefs.getString("quoteRef", "QS. Ar-Ra'd: 28") ?: ""
            val scheduleLine = prefs.getString(
                "scheduleLine",
                "Subuh 04:14 • Dzuhur 11:54 • Ashar 15:21 • Maghrib 18:08 • Isya 19:24"
            ) ?: ""

            val makkahFmt = SimpleDateFormat("HH:mm", Locale.US).apply {
                timeZone = TimeZone.getTimeZone("Asia/Riyadh")
            }
            val makkahTime = makkahFmt.format(Date())

            val s = w / 1080f
            val cardPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.argb(150, 6, 20, 26)
            }
            val goldPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.parseColor("#F7D88B")
                textAlign = Paint.Align.CENTER
                textSize = 30f * s
                isFakeBoldText = true
            }
            val whitePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.WHITE
                textAlign = Paint.Align.CENTER
                textSize = 32f * s
            }
            val subPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.parseColor("#D8EFE5")
                textAlign = Paint.Align.CENTER
                textSize = 26f * s
                isFakeBoldText = true
            }

            // Header badge below OS lock clock
            canvas.drawText("LIVE MAKKAH $makkahTime AST  •  ${city.uppercase(Locale.ROOT)}", w / 2f, h * 0.16f, goldPaint)

            // Upper quote card in night sky
            val quoteRect = RectF(w * 0.08f, h * 0.185f, w * 0.92f, h * 0.34f)
            canvas.drawRoundRect(quoteRect, 36f * s, 36f * s, cardPaint)
            drawWrappedText(canvas, "\"$quoteText\"", w / 2f, quoteRect.top + 66f * s, quoteRect.width() - 64f * s, 44f * s, whitePaint)
            canvas.drawText("— $quoteRef —", w / 2f, quoteRect.bottom - 34f * s, goldPaint)

            // Bottom prayer schedule bar
            val schedRect = RectF(w * 0.06f, h * 0.86f, w * 0.94f, h * 0.935f)
            canvas.drawRoundRect(schedRect, 32f * s, 32f * s, cardPaint)
            canvas.drawText("JADWAL SHOLAT HARI INI", w / 2f, schedRect.top + 46f * s, goldPaint)
            canvas.drawText(scheduleLine, w / 2f, schedRect.bottom - 34f * s, subPaint)
        }

        private fun drawWrappedText(
            canvas: Canvas,
            text: String,
            cx: Float,
            startY: Float,
            maxWidth: Float,
            lineHeight: Float,
            paint: Paint
        ) {
            val words = text.split(" ")
            var line = ""
            var y = startY
            var linesDrawn = 0
            for (word in words) {
                val test = if (line.isEmpty()) word else "$line $word"
                if (paint.measureText(test) > maxWidth && line.isNotEmpty()) {
                    canvas.drawText(line, cx, y, paint)
                    line = word
                    y += lineHeight
                    linesDrawn++
                    if (linesDrawn >= 3) break
                } else {
                    line = test
                }
            }
            if (line.isNotEmpty() && linesDrawn < 3) {
                canvas.drawText(line, cx, y, paint)
            }
        }
    }
}
