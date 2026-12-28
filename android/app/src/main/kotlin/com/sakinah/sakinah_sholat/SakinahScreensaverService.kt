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
import android.service.dreams.DreamService
import android.view.View
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.sin

class SakinahScreensaverService : DreamService() {
    private var saverView: SakinahScreensaverView? = null

    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        isInteractive = false
        isFullscreen = true
        isScreenBright = true
        val view = SakinahScreensaverView(this)
        saverView = view
        setContentView(view)
    }

    override fun onDreamingStarted() {
        super.onDreamingStarted()
        saverView?.startAnimating()
    }

    override fun onDreamingStopped() {
        saverView?.stopAnimating()
        super.onDreamingStopped()
    }

    override fun onDetachedFromWindow() {
        saverView?.releaseResources()
        saverView = null
        super.onDetachedFromWindow()
    }
}

private class SakinahScreensaverView(context: Context) : View(context) {
    private var running = false
    private var tick = 0L
    private var makkahBitmap: Bitmap? = null

    private val frameRunnable = object : Runnable {
        override fun run() {
            if (!running) return
            tick++
            invalidate()
            postDelayed(this, 100) // ~10 FPS smooth ambient screensaver
        }
    }

    fun startAnimating() {
        if (running) return
        running = true
        if (makkahBitmap == null) {
            try {
                makkahBitmap = BitmapFactory.decodeResource(resources, R.drawable.makkah_live)
            } catch (_: Exception) {}
        }
        removeCallbacks(frameRunnable)
        post(frameRunnable)
    }

    fun stopAnimating() {
        running = false
        removeCallbacks(frameRunnable)
    }

    fun releaseResources() {
        stopAnimating()
        makkahBitmap?.recycle()
        makkahBitmap = null
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        val w = width.toFloat()
        val h = height.toFloat()
        if (w <= 0f || h <= 0f) return

        val prefs = context.applicationContext.getSharedPreferences("sakinah_live_wp", Context.MODE_PRIVATE)
        val themeId = prefs.getString("themeId", "live_makkah") ?: "live_makkah"
        val bgTop = prefs.getInt("bgTop", Color.parseColor("#04111A"))
        val bgBottom = prefs.getInt("bgBottom", Color.parseColor("#0C2634"))
        val accentColor = prefs.getInt("accentColor", Color.parseColor("#F6DCA3"))
        val textColor = prefs.getInt("textColor", Color.WHITE)
        val subtextColor = prefs.getInt("subtextColor", Color.parseColor("#DCE7EE"))
        val cardBgColor = prefs.getInt("cardBgColor", Color.argb(145, 5, 16, 24))

        val city = prefs.getString("city", "Indonesia") ?: "Indonesia"
        val hijriDate = prefs.getString("hijriDate", "") ?: ""
        val quoteArabic = prefs.getString(
            "quoteArabic",
            "أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ"
        ) ?: ""
        val quoteTranslation = prefs.getString(
            "quoteTranslation",
            "Ingatlah, hanya dengan mengingat Allah hati menjadi tenteram."
        ) ?: ""
        val quoteRef = prefs.getString("quoteRef", "QS. Ar-Ra'd: 28") ?: "QS. Ar-Ra'd: 28"
        val scheduleLine = prefs.getString(
            "scheduleLine",
            "Subuh 04:20 • Dzuhur 11:45 • Ashar 15:05 • Maghrib 17:52 • Isya 19:05"
        ) ?: ""
        val showArabic = prefs.getBoolean("showArabic", true)
        val showDate = prefs.getBoolean("showDate", true)
        val showSchedule = prefs.getBoolean("showSchedule", true)

        val t = tick * 0.05
        val isLandscape = w > h
        val minDim = min(w, h)
        // Subtle OLED burn-in protection drift
        val driftX = (sin(t * 0.06) * 8.0).toFloat()
        val driftY = (cos(t * 0.05) * 8.0).toFloat()

        // 1. Background (Live Makkah animated photo OR selected gradient theme)
        val bmp = makkahBitmap
        if (themeId == "live_makkah" && bmp != null && !bmp.isRecycled) {
            val scaleBreath = 1.03f + (sin(t * 0.25).toFloat() * 0.02f)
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
            canvas.drawBitmap(
                bmp,
                null,
                Rect(left, top, (left + drawW).toInt(), (top + drawH).toInt()),
                Paint(Paint.FILTER_BITMAP_FLAG)
            )
            val scrim = Paint().apply {
                shader = LinearGradient(
                    0f, 0f, 0f, h,
                    intArrayOf(
                        Color.argb(185, 4, 15, 22),
                        Color.argb(95, 4, 15, 22),
                        Color.argb(110, 4, 15, 22),
                        Color.argb(215, 4, 15, 22)
                    ),
                    floatArrayOf(0f, 0.35f, 0.68f, 1f),
                    Shader.TileMode.CLAMP
                )
            }
            canvas.drawRect(0f, 0f, w, h, scrim)

            // Floating warm golden ambient sparks
            val starPaint = Paint(Paint.ANTI_ALIAS_FLAG)
            for (i in 0 until 20) {
                val px = ((i * 197.3f + (sin(t * 0.25 + i) * 28f).toFloat()) % w + w) % w
                val py = ((i * 131.7f - (tick * (0.4f + (i % 3) * 0.25f))) % h + h) % h
                val alpha = (95 + (sin(t * 0.9 + i * 1.4) * 85).toInt()).coerceIn(30, 210)
                starPaint.color = Color.argb(alpha, 246, 220, 163)
                canvas.drawCircle(px, py, 1.8f + (i % 3) * 1.1f, starPaint)
            }
        } else {
            val bgPaint = Paint().apply {
                shader = LinearGradient(
                    0f, 0f, 0f, h,
                    bgTop, bgBottom,
                    Shader.TileMode.CLAMP
                )
            }
            canvas.drawRect(0f, 0f, w, h, bgPaint)
        }

        val now = Date()
        val timeFmt = SimpleDateFormat("HH:mm", Locale.getDefault())
        val secFmt = SimpleDateFormat("ss", Locale.getDefault())
        val dateFmt = SimpleDateFormat("EEEE, d MMMM yyyy", Locale("id", "ID"))

        val padX = w * (if (isLandscape) 0.08f else 0.07f)
        val centerX = w / 2f + driftX

        // 2. Top Header (City + Hijri/Gregorian date + Big Live Clock)
        val clockY = (if (isLandscape) h * 0.28f else h * 0.22f) + driftY
        if (showDate) {
            val badgePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = accentColor
                textSize = (minDim * 0.032f).coerceIn(22f, 38f)
                isFakeBoldText = true
                textAlign = Paint.Align.CENTER
            }
            val headerLabel = buildString {
                append(if (themeId == "live_makkah") "LIVE MAKKAH • " else "SAKINAH • ")
                append(city.uppercase(Locale.getDefault()))
                if (hijriDate.isNotEmpty()) {
                    append(" • ")
                    append(hijriDate)
                }
            }
            canvas.drawText(headerLabel, centerX, clockY - minDim * 0.13f, badgePaint)

            val datePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = subtextColor
                textSize = (minDim * 0.026f).coerceIn(18f, 30f)
                textAlign = Paint.Align.CENTER
            }
            canvas.drawText(dateFmt.format(now), centerX, clockY - minDim * 0.088f, datePaint)
        }

        val clockPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = textColor
            textSize = (minDim * (if (isLandscape) 0.17f else 0.16f)).coerceIn(72f, 180f)
            isFakeBoldText = true
            textAlign = Paint.Align.CENTER
        }
        val clockText = "${timeFmt.format(now)}:${secFmt.format(now)}"
        canvas.drawText(clockText, centerX, clockY + minDim * 0.05f, clockPaint)

        // 3. Center Quran Quote Card (respecting showArabic)
        val cardWidth = w - padX * 2f
        val quoteTop = (if (isLandscape) h * 0.42f else h * 0.37f) + driftY
        val quoteBottom = (if (showSchedule) (if (isLandscape) h * 0.77f else h * 0.74f) else h * 0.86f) + driftY
        val cardRect = RectF(padX + driftX, quoteTop, padX + cardWidth + driftX, quoteBottom)
        val cardPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = cardBgColor }
        val strokePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = 2f
            color = Color.argb(110, Color.red(accentColor), Color.green(accentColor), Color.blue(accentColor))
        }
        canvas.drawRoundRect(cardRect, 28f, 28f, cardPaint)
        canvas.drawRoundRect(cardRect, 28f, 28f, strokePaint)

        var cursorY = quoteTop + (quoteBottom - quoteTop) * 0.24f
        if (showArabic && quoteArabic.isNotEmpty()) {
            val arabicPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = textColor
                textSize = (minDim * 0.044f).coerceIn(26f, 52f)
                textAlign = Paint.Align.CENTER
            }
            val arabicLines = wrapText(quoteArabic, arabicPaint, cardWidth - 56f).take(2)
            for (line in arabicLines) {
                canvas.drawText(line, centerX, cursorY, arabicPaint)
                cursorY += arabicPaint.textSize * 1.4f
            }
            cursorY += 8f
        }

        val transPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = subtextColor
            textSize = (minDim * 0.031f).coerceIn(20f, 36f)
            textAlign = Paint.Align.CENTER
        }
        val transLines = wrapText("\"$quoteTranslation\"", transPaint, cardWidth - 56f).take(3)
        for (line in transLines) {
            if (cursorY < quoteBottom - 44f) {
                canvas.drawText(line, centerX, cursorY, transPaint)
                cursorY += transPaint.textSize * 1.35f
            }
        }

        val refPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = accentColor
            textSize = (minDim * 0.028f).coerceIn(18f, 32f)
            isFakeBoldText = true
            textAlign = Paint.Align.CENTER
        }
        canvas.drawText(quoteRef, centerX, quoteBottom - 22f, refPaint)

        // 4. Bottom 5 Prayer Times Bar (respecting showSchedule)
        if (showSchedule && scheduleLine.isNotEmpty()) {
            val barTop = (if (isLandscape) h * 0.81f else h * 0.79f) + driftY
            val barBottom = (if (isLandscape) h * 0.94f else h * 0.92f) + driftY
            val barRect = RectF(padX + driftX, barTop, padX + cardWidth + driftX, barBottom)
            canvas.drawRoundRect(barRect, 24f, 24f, cardPaint)
            canvas.drawRoundRect(barRect, 24f, 24f, strokePaint)

            val schedTitlePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = accentColor
                textSize = (minDim * 0.024f).coerceIn(16f, 26f)
                isFakeBoldText = true
                textAlign = Paint.Align.CENTER
            }
            canvas.drawText("JADWAL SHOLAT HARI INI", centerX, barTop + (barBottom - barTop) * 0.38f, schedTitlePaint)

            val schedPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = textColor
                textSize = (minDim * (if (isLandscape) 0.032f else 0.027f)).coerceIn(18f, 34f)
                isFakeBoldText = true
                textAlign = Paint.Align.CENTER
            }
            val lines = wrapText(scheduleLine, schedPaint, cardWidth - 36f).take(2)
            var sy = barTop + (barBottom - barTop) * 0.74f
            if (lines.size > 1) sy -= schedPaint.textSize * 0.45f
            for (line in lines) {
                canvas.drawText(line, centerX, sy, schedPaint)
                sy += schedPaint.textSize * 1.2f
            }
        }
    }

    private fun wrapText(text: String, paint: Paint, maxWidth: Float): List<String> {
        val words = text.split(Regex("\\s+")).filter { it.isNotEmpty() }
        val lines = mutableListOf<String>()
        var current = ""
        for (word in words) {
            val candidate = if (current.isEmpty()) word else "$current $word"
            if (paint.measureText(candidate) <= maxWidth) {
                current = candidate
            } else {
                if (current.isNotEmpty()) lines.add(current)
                current = word
            }
        }
        if (current.isNotEmpty()) lines.add(current)
        return lines
    }
}
