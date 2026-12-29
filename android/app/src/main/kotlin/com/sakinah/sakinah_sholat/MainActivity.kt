package com.sakinah.sakinah_sholat

import android.Manifest
import android.app.Activity
import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.WallpaperManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.location.Geocoder
import android.location.Location
import android.location.LocationManager
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build
import android.os.CancellationSignal
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.provider.Settings
import android.util.Base64
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.util.Calendar
import java.util.Locale
import java.util.TimeZone
import kotlin.math.max
import kotlin.math.roundToInt

class MainActivity : FlutterActivity(), SensorEventListener {
    private val methodChannelName = "sakinah/native"
    private val compassChannelName = "sakinah/compass"
    private val reqCamera = 4001
    private val reqGallery = 4002
    private val reqCameraPermission = 4003
    private val reqNotifPermission = 4004
    private val reqLocationPermission = 4005

    private var pendingPhotoResult: MethodChannel.Result? = null
    private var pendingAuthResult: MethodChannel.Result? = null
    private var pendingLocationResult: MethodChannel.Result? = null
    private var compassSink: EventChannel.EventSink? = null
    private var sensorManager: SensorManager? = null
    private var strictPrayerLockActive: Boolean = false
    private var isPickingPhoto: Boolean = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        ensureNotificationChannel()

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, methodChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getCurrentLocation" -> {
                        requestCurrentLocation(result)
                    }
                    "capturePrayerPhoto" -> {
                        val source = call.argument<String>("source") ?: "camera"
                        launchPhotoPicker(source, result)
                    }
                    "startWebAuth" -> {
                        val url = call.argument<String>("url") ?: ""
                        launchWebAuth(url, result)
                    }
                    "schedulePrayerNotifications" -> {
                        @Suppress("UNCHECKED_CAST")
                        val items = call.argument<List<Map<String, Any>>>("items") ?: emptyList()
                        val ok = schedulePrayerAlarms(items)
                        result.success(ok)
                    }
                    "playTestAlarmSound" -> {
                        result.success(playBriefAlarmTone())
                    }
                    "setWallpaper" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        val target = call.argument<String>("target") ?: "both"
                        if (bytes == null || bytes.isEmpty()) {
                            result.success(null)
                        } else {
                            result.success(applyDeviceWallpaper(bytes, target))
                        }
                    }
                    "syncWallpaperConfig" -> {
                        val prefs = applicationContext.getSharedPreferences("sakinah_live_wp", Context.MODE_PRIVATE)
                        val editor = prefs.edit()
                        call.argument<String>("themeId")?.let { editor.putString("themeId", it) }
                        call.argument<Number>("bgTop")?.let { editor.putInt("bgTop", it.toInt()) }
                        call.argument<Number>("bgBottom")?.let { editor.putInt("bgBottom", it.toInt()) }
                        call.argument<Number>("accentColor")?.let { editor.putInt("accentColor", it.toInt()) }
                        call.argument<Number>("textColor")?.let { editor.putInt("textColor", it.toInt()) }
                        call.argument<Number>("subtextColor")?.let { editor.putInt("subtextColor", it.toInt()) }
                        call.argument<Number>("cardBgColor")?.let { editor.putInt("cardBgColor", it.toInt()) }
                        call.argument<String>("city")?.let { editor.putString("city", it) }
                        call.argument<String>("hijriDate")?.let { editor.putString("hijriDate", it) }
                        call.argument<String>("quoteArabic")?.let { editor.putString("quoteArabic", it) }
                        call.argument<String>("quoteTranslation")?.let { editor.putString("quoteTranslation", it) }
                        call.argument<String>("quoteRef")?.let { editor.putString("quoteRef", it) }
                        call.argument<String>("scheduleLine")?.let { editor.putString("scheduleLine", it) }
                        call.argument<Boolean>("showArabic")?.let { editor.putBoolean("showArabic", it) }
                        call.argument<Boolean>("showDate")?.let { editor.putBoolean("showDate", it) }
                        call.argument<Boolean>("showSchedule")?.let { editor.putBoolean("showSchedule", it) }
                        editor.apply()
                        result.success(true)
                    }
                    "openAndroidScreensaverSettings" -> {
                        try {
                            startActivity(Intent(Settings.ACTION_DREAM_SETTINGS))
                            result.success("opened")
                        } catch (_: Exception) {
                            try {
                                startActivity(Intent(Settings.ACTION_DISPLAY_SETTINGS))
                                result.success("opened")
                            } catch (_: Exception) {
                                result.success(null)
                            }
                        }
                    }
                    "setKeepScreenOn" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        runOnUiThread {
                            if (enabled) {
                                window.addFlags(android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                            } else {
                                window.clearFlags(android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                            }
                        }
                        result.success(true)
                    }
                    "hasOverlayPermission" -> {
                        val granted = Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
                            Settings.canDrawOverlays(this@MainActivity)
                        result.success(granted)
                    }
                    "requestOverlayPermission" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
                            !Settings.canDrawOverlays(this@MainActivity)
                        ) {
                            try {
                                val intent = Intent(
                                    Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                    Uri.parse("package:$packageName")
                                )
                                startActivity(intent)
                                result.success(true)
                            } catch (_: Exception) {
                                result.success(false)
                            }
                        } else {
                            result.success(true)
                        }
                    }
                    "openLiveMakkahWallpaper" -> {
                        val city = call.argument<String>("city") ?: "Jakarta"
                        val quoteTranslation = call.argument<String>("quoteTranslation") ?: ""
                        val quoteRef = call.argument<String>("quoteRef") ?: ""
                        val scheduleLine = call.argument<String>("scheduleLine") ?: ""
                        val prefs = applicationContext.getSharedPreferences("sakinah_live_wp", Context.MODE_PRIVATE)
                        prefs.edit()
                            .putString("city", city)
                            .putString("quoteTranslation", quoteTranslation)
                            .putString("quoteRef", quoteRef)
                            .putString("scheduleLine", scheduleLine)
                            .apply()
                        try {
                            val intent = Intent(WallpaperManager.ACTION_CHANGE_LIVE_WALLPAPER).apply {
                                putExtra(
                                    WallpaperManager.EXTRA_LIVE_WALLPAPER_COMPONENT,
                                    android.content.ComponentName(
                                        this@MainActivity,
                                        MakkahLiveWallpaperService::class.java
                                    )
                                )
                            }
                            startActivity(intent)
                            result.success("opened")
                        } catch (_: Exception) {
                            try {
                                startActivity(Intent(WallpaperManager.ACTION_LIVE_WALLPAPER_CHOOSER))
                                result.success("opened")
                            } catch (_: Exception) {
                                result.success(null)
                            }
                        }
                    }
                    "openExternalUrl" -> {
                        val url = call.argument<String>("url") ?: ""
                        if (url.isNotEmpty()) {
                            try {
                                startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
                                result.success(true)
                            } catch (_: Exception) {
                                result.success(false)
                            }
                        } else {
                            result.success(false)
                        }
                    }
                    "setLockTaskMode" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        strictPrayerLockActive = enabled
                        try {
                            if (enabled && !isPickingPhoto) {
                                startLockTask()
                            } else {
                                stopLockTask()
                            }
                        } catch (_: Exception) {}
                        result.success(null)
                    }
                    "openAppSettings" -> {
                        try {
                            val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                                data = Uri.fromParts("package", packageName, null)
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }
                    "shareText" -> {
                        val text = call.argument<String>("text") ?: ""
                        if (text.isNotEmpty()) {
                            val sendIntent = Intent(Intent.ACTION_SEND).apply {
                                putExtra(Intent.EXTRA_TEXT, text)
                                type = "text/plain"
                            }
                            startActivity(Intent.createChooser(sendIntent, "Bagikan Ayat Al-Qur'an"))
                            result.success(true)
                        } else {
                            result.success(false)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, compassChannelName)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    compassSink = events
                    sensorManager = getSystemService(Context.SENSOR_SERVICE) as? SensorManager
                    val rotation = sensorManager?.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
                    if (rotation != null) {
                        sensorManager?.registerListener(
                            this@MainActivity,
                            rotation,
                            SensorManager.SENSOR_DELAY_UI
                        )
                    }
                }

                override fun onCancel(arguments: Any?) {
                    sensorManager?.unregisterListener(this@MainActivity)
                    compassSink = null
                }
            })
    }

    private fun applyDeviceWallpaper(bytes: ByteArray, target: String): String? {
        return try {
            val bitmap = BitmapFactory.decodeByteArray(bytes, 0, bytes.size) ?: return null
            val wm = WallpaperManager.getInstance(applicationContext)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                val flags = when (target) {
                    "home" -> WallpaperManager.FLAG_SYSTEM
                    "lock" -> WallpaperManager.FLAG_LOCK
                    else -> WallpaperManager.FLAG_SYSTEM or WallpaperManager.FLAG_LOCK
                }
                wm.setBitmap(bitmap, null, true, flags)
            } else {
                wm.setBitmap(bitmap)
            }
            "applied"
        } catch (_: Exception) {
            null
        }
    }

    private var activeMediaPlayer: android.media.MediaPlayer? = null

    private fun playBriefAlarmTone(): Boolean {
        return try {
            val current = activeMediaPlayer
            if (current != null && current.isPlaying) {
                current.stop()
                current.release()
                activeMediaPlayer = null
                return true
            }
            val player = android.media.MediaPlayer.create(applicationContext, R.raw.adzan_sakinah)
                ?: return false
            activeMediaPlayer = player
            player.setOnCompletionListener { mp ->
                mp.release()
                if (activeMediaPlayer == mp) activeMediaPlayer = null
            }
            player.start()
            Handler(Looper.getMainLooper()).postDelayed({
                try {
                    if (activeMediaPlayer == player && player.isPlaying) {
                        player.stop()
                        player.release()
                        activeMediaPlayer = null
                    }
                } catch (_: Exception) {}
            }, 8000)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun launchPhotoPicker(source: String, result: MethodChannel.Result) {
        if (pendingPhotoResult != null) {
            result.success(null)
            return
        }
        // Temporarily pause screen pinning & relaunch guard so Android allows opening Camera/Gallery.
        isPickingPhoto = true
        try {
            stopLockTask()
        } catch (_: Exception) {}

        pendingPhotoResult = result
        if (source == "camera") {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
                checkSelfPermission(Manifest.permission.CAMERA) != PackageManager.PERMISSION_GRANTED
            ) {
                requestPermissions(arrayOf(Manifest.permission.CAMERA), reqCameraPermission)
                return
            }
            startCameraCaptureIntent()
        } else {
            startGalleryPickerIntent()
        }
    }

    private fun startCameraCaptureIntent() {
        try {
            val intent = Intent(MediaStore.ACTION_IMAGE_CAPTURE)
            @Suppress("DEPRECATION")
            startActivityForResult(intent, reqCamera)
        } catch (_: SecurityException) {
            isPickingPhoto = false
            pendingPhotoResult?.success("error:camera_permission_denied")
            pendingPhotoResult = null
        } catch (_: Exception) {
            isPickingPhoto = false
            pendingPhotoResult?.success("error:camera_unavailable")
            pendingPhotoResult = null
        }
    }

    private fun startGalleryPickerIntent() {
        try {
            val intent = Intent(Intent.ACTION_GET_CONTENT).apply {
                type = "image/*"
                addCategory(Intent.CATEGORY_OPENABLE)
            }
            @Suppress("DEPRECATION")
            startActivityForResult(
                Intent.createChooser(intent, "Pilih Foto Bukti Sholat"),
                reqGallery
            )
        } catch (_: Exception) {
            isPickingPhoto = false
            pendingPhotoResult?.success("error:gallery_unavailable")
            pendingPhotoResult = null
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == reqCameraPermission) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            if (granted) {
                startCameraCaptureIntent()
            } else {
                isPickingPhoto = false
                pendingPhotoResult?.success("error:camera_permission_denied")
                pendingPhotoResult = null
            }
        } else if (requestCode == reqLocationPermission) {
            val granted = grantResults.any { it == PackageManager.PERMISSION_GRANTED }
            if (granted) {
                fetchAndroidLocation()
            } else {
                pendingLocationResult?.success(null)
                pendingLocationResult = null
            }
        }
    }

    private fun requestCurrentLocation(result: MethodChannel.Result) {
        if (pendingLocationResult != null) {
            result.success(null)
            return
        }
        pendingLocationResult = result
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val hasFine = checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) ==
                PackageManager.PERMISSION_GRANTED
            val hasCoarse = checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) ==
                PackageManager.PERMISSION_GRANTED
            if (!hasFine && !hasCoarse) {
                requestPermissions(
                    arrayOf(
                        Manifest.permission.ACCESS_COARSE_LOCATION,
                        Manifest.permission.ACCESS_FINE_LOCATION
                    ),
                    reqLocationPermission
                )
                return
            }
        }
        fetchAndroidLocation()
    }

    @android.annotation.SuppressLint("MissingPermission")
    private fun fetchAndroidLocation() {
        val lm = getSystemService(Context.LOCATION_SERVICE) as? LocationManager
        if (lm == null) {
            deliverAndroidLocation(null)
            return
        }
        val providers = listOf(
            LocationManager.NETWORK_PROVIDER,
            LocationManager.GPS_PROVIDER,
            LocationManager.PASSIVE_PROVIDER
        )
        var best: Location? = null
        for (p in providers) {
            try {
                val loc = lm.getLastKnownLocation(p)
                if (loc != null && (best == null || loc.time > best.time)) {
                    best = loc
                }
            } catch (_: Exception) {}
        }

        val nowMs = System.currentTimeMillis()
        if (best != null && nowMs - best.time < 30 * 60 * 1000L) {
            deliverAndroidLocation(best)
            return
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val activeProvider = listOf(
                LocationManager.NETWORK_PROVIDER,
                LocationManager.GPS_PROVIDER
            ).firstOrNull {
                try {
                    lm.isProviderEnabled(it)
                } catch (_: Exception) {
                    false
                }
            }
            if (activeProvider != null) {
                val signal = CancellationSignal()
                Handler(Looper.getMainLooper()).postDelayed({
                    try {
                        signal.cancel()
                    } catch (_: Exception) {}
                    if (pendingLocationResult != null) {
                        deliverAndroidLocation(best)
                    }
                }, 6000)
                try {
                    lm.getCurrentLocation(activeProvider, signal, mainExecutor) { loc ->
                        deliverAndroidLocation(loc ?: best)
                    }
                    return
                } catch (_: Exception) {}
            }
        }
        deliverAndroidLocation(best)
    }

    private fun deliverAndroidLocation(loc: Location?) {
        val callback = pendingLocationResult ?: return
        pendingLocationResult = null
        if (loc == null) {
            Handler(Looper.getMainLooper()).post { callback.success(null) }
            return
        }
        val lat = loc.latitude
        val lng = loc.longitude
        val tzOffset = (TimeZone.getDefault().getOffset(System.currentTimeMillis()) / 3600000.0)
            .roundToInt()

        Thread {
            var cityName = ""
            try {
                val geocoder = Geocoder(applicationContext, Locale("id", "ID"))
                @Suppress("DEPRECATION")
                val list = geocoder.getFromLocation(lat, lng, 1)
                val addr = list?.firstOrNull()
                val rawName = addr?.subAdminArea
                    ?: addr?.locality
                    ?: addr?.adminArea
                    ?: ""
                cityName = rawName
                    .replace(Regex("^(Kota|City of)\\s+", RegexOption.IGNORE_CASE), "")
                    .trim()
            } catch (_: Exception) {}
            val payload = hashMapOf<String, Any>(
                "latitude" to lat,
                "longitude" to lng,
                "cityName" to cityName,
                "tzOffsetHours" to tzOffset
            )
            Handler(Looper.getMainLooper()).post {
                callback.success(payload)
            }
        }.start()
    }

    private fun launchWebAuth(url: String, result: MethodChannel.Result) {
        if (url.isEmpty()) {
            result.error("INVALID_URL", "URL login tidak valid.", null)
            return
        }
        pendingAuthResult = result
        try {
            val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url))
            startActivity(intent)
        } catch (e: Exception) {
            pendingAuthResult = null
            result.error("AUTH_LAUNCH_FAILED", e.message, null)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        val data = intent.data
        if (data != null && data.scheme == "sakinah") {
            pendingAuthResult?.success(data.toString())
            pendingAuthResult = null
        }
    }

    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        if (strictPrayerLockActive && !isPickingPhoto) {
            val canOverlay = Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
                Settings.canDrawOverlays(this)
            if (canOverlay) {
                Handler(Looper.getMainLooper()).postDelayed({
                    if (strictPrayerLockActive && !isPickingPhoto && !isFinishing) {
                        try {
                            val relaunch = Intent(applicationContext, MainActivity::class.java).apply {
                                addFlags(
                                    Intent.FLAG_ACTIVITY_NEW_TASK or
                                        Intent.FLAG_ACTIVITY_REORDER_TO_FRONT or
                                        Intent.FLAG_ACTIVITY_SINGLE_TOP
                                )
                            }
                            applicationContext.startActivity(relaunch)
                        } catch (_: Exception) {}
                    }
                }, 260)
            }
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == reqCamera || requestCode == reqGallery) {
            isPickingPhoto = false
            val callback = pendingPhotoResult
            pendingPhotoResult = null
            if (resultCode != Activity.RESULT_OK || data == null) {
                callback?.success(null)
                if (strictPrayerLockActive) {
                    Handler(Looper.getMainLooper()).postDelayed({
                        if (strictPrayerLockActive && !isPickingPhoto) {
                            try {
                                startLockTask()
                            } catch (_: Exception) {}
                        }
                    }, 350)
                }
                return
            }
            val bitmap: Bitmap? = if (requestCode == reqCamera) {
                @Suppress("DEPRECATION")
                data.extras?.get("data") as? Bitmap
            } else {
                data.data?.let { uri ->
                    contentResolver.openInputStream(uri)?.use { stream ->
                        BitmapFactory.decodeStream(stream)
                    }
                }
            }
            if (bitmap == null) {
                callback?.success(null)
                return
            }
            callback?.success(encodeBitmapToDataUrl(bitmap))
        }
    }

    private fun encodeBitmapToDataUrl(source: Bitmap): String {
        val maxSide = 720
        val longest = max(source.width, source.height)
        val resized = if (longest > maxSide) {
            val scale = maxSide.toFloat() / longest.toFloat()
            Bitmap.createScaledBitmap(
                source,
                (source.width * scale).roundToInt(),
                (source.height * scale).roundToInt(),
                true
            )
        } else {
            source
        }
        val out = ByteArrayOutputStream()
        resized.compress(Bitmap.CompressFormat.JPEG, 68, out)
        val b64 = Base64.encodeToString(out.toByteArray(), Base64.NO_WRAP)
        return "data:image/jpeg;base64,$b64"
    }

    private fun ensureNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val alarmUri = Uri.parse("android.resource://$packageName/raw/adzan_sakinah")
            val audioAttrs = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ALARM)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
            val channel = NotificationChannel(
                PrayerAlarmReceiver.CHANNEL_ID,
                "Alarm Adzan Waktu Sholat",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Alarm suara adzan & pengingat pra-adzan Sakinah"
                setSound(alarmUri, audioAttrs)
                enableVibration(true)
            }
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            manager.createNotificationChannel(channel)
        }
    }

    private fun schedulePrayerAlarms(items: List<Map<String, Any>>): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) {
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), reqNotifPermission)
        }
        val alarmManager = getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return false
        val now = Calendar.getInstance()
        for (item in items) {
            val id = (item["id"] as? Number)?.toInt() ?: continue
            val title = item["title"] as? String ?: continue
            val body = item["body"] as? String ?: continue
            val hour = (item["hour"] as? Number)?.toInt() ?: continue
            val minute = (item["minute"] as? Number)?.toInt() ?: continue

            val target = Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, hour)
                set(Calendar.MINUTE, minute)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
                if (before(now)) add(Calendar.DAY_OF_YEAR, 1)
            }

            val intent = Intent(this, PrayerAlarmReceiver::class.java).apply {
                putExtra("id", id)
                putExtra("title", title)
                putExtra("body", body)
            }
            val pi = PendingIntent.getBroadcast(
                this,
                id,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            alarmManager.setInexactRepeating(
                AlarmManager.RTC_WAKEUP,
                target.timeInMillis,
                AlarmManager.INTERVAL_DAY,
                pi
            )
        }
        return true
    }

    override fun onSensorChanged(event: SensorEvent?) {
        if (event?.sensor?.type == Sensor.TYPE_ROTATION_VECTOR) {
            val rotationMatrix = FloatArray(9)
            val orientation = FloatArray(3)
            SensorManager.getRotationMatrixFromVector(rotationMatrix, event.values)
            SensorManager.getOrientation(rotationMatrix, orientation)
            val azimuthDeg = ((Math.toDegrees(orientation[0].toDouble()) + 360.0) % 360.0)
            compassSink?.success(azimuthDeg)
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
}

class PrayerAlarmReceiver : BroadcastReceiver() {
    companion object {
        const val CHANNEL_ID = "sakinah_prayer_alarms_v2"
    }

    override fun onReceive(context: Context, intent: Intent) {
        val id = intent.getIntExtra("id", 101)
        val title = intent.getStringExtra("title") ?: "Waktunya Sholat"
        val body = intent.getStringExtra("body")
            ?: "Tunaikan sholat dan lampirkan foto bukti sholat di Sakinah."

        val openApp = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pi = PendingIntent.getActivity(
            context,
            id,
            openApp,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            android.app.Notification.Builder(context, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            android.app.Notification.Builder(context)
        }

        val largeIcon = try {
            BitmapFactory.decodeResource(context.resources, R.mipmap.ic_launcher)
        } catch (_: Exception) {
            null
        }

        val notification = builder
            .setContentTitle(title)
            .setContentText(body)
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setLargeIcon(largeIcon)
            .setColor(0xFF114232.toInt())
            .setContentIntent(pi)
            .setCategory(android.app.Notification.CATEGORY_ALARM)
            .setAutoCancel(true)
            .build()

        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.notify(id, notification)
    }
}
