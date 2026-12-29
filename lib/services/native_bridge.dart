import 'package:flutter/services.dart';

class NativeBridge {
  static const MethodChannel _channel = MethodChannel('sakinah/native');
  static const EventChannel _compassChannel = EventChannel('sakinah/compass');

  /// Fetches native GPS/Network coordinates and reverse-geocoded city name on Android/iOS.
  static Future<Map<String, dynamic>?> getCurrentLocation() async {
    try {
      final raw = await _channel.invokeMethod<dynamic>('getCurrentLocation');
      if (raw is Map) {
        return raw.map((k, v) => MapEntry(k.toString(), v));
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Opens camera or gallery, stamps GPS + real-time clock + prayer verification watermark,
  /// and returns a compressed JPEG data URL (data:image/jpeg;base64,...).
  static Future<String?> capturePrayerPhoto({
    required String source,
    String prayerName = 'Sholat',
    String cityName = '',
    double? latitude,
    double? longitude,
    String hijriDate = '',
  }) async {
    try {
      return await _channel.invokeMethod<String>(
        'capturePrayerPhoto',
        {
          'source': source,
          'prayerName': prayerName,
          'cityName': cityName,
          'latitude': latitude,
          'longitude': longitude,
          'hijriDate': hijriDate,
        },
      );
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Launches native Google Sign-In web session (iOS ASWebAuthenticationSession / Android Browser).
  static Future<String?> startWebAuth({
    required String url,
    String callbackScheme = 'sakinah',
  }) async {
    try {
      return await _channel.invokeMethod<String>(
        'startWebAuth',
        {
          'url': url,
          'callbackScheme': callbackScheme,
        },
      );
    } on MissingPluginException {
      throw const NativeBridgeException(
        'Login Google native aktif saat aplikasi dijalankan di iPhone atau Android.',
      );
    } on PlatformException catch (e) {
      throw NativeBridgeException(e.message ?? 'Gagal masuk dengan Google.');
    }
  }

  /// Schedules daily local alarm notifications for enabled prayers (and optional pre-adzan reminders).
  static Future<bool> schedulePrayerNotifications(
    List<Map<String, dynamic>> items,
  ) async {
    try {
      final ok = await _channel.invokeMethod<bool>(
        'schedulePrayerNotifications',
        {'items': items},
      );
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Plays a brief test alarm chime on Android/iOS.
  static Future<bool> playTestAlarmSound() async {
    try {
      final ok = await _channel.invokeMethod<bool>('playTestAlarmSound');
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Sets HD PNG bytes as Android Wallpaper ('home', 'lock', 'both') or saves to iOS Photos Library.
  /// Returns 'applied' on Android, 'saved_to_photos' on iOS, or null if unsupported/failed.
  static Future<String?> setWallpaper(
    Uint8List pngBytes, {
    String target = 'both',
  }) async {
    try {
      return await _channel.invokeMethod<String>(
        'setWallpaper',
        {
          'bytes': pngBytes,
          'target': target,
        },
      );
    } catch (_) {
      return null;
    }
  }

  /// Opens the Android Native Live Wallpaper picker pre-selected to MakkahLiveWallpaperService.
  static Future<String?> openLiveMakkahWallpaper({
    required String city,
    required String quoteTranslation,
    required String quoteRef,
    required String scheduleLine,
  }) async {
    try {
      return await _channel.invokeMethod<String>(
        'openLiveMakkahWallpaper',
        {
          'city': city,
          'quoteTranslation': quoteTranslation,
          'quoteRef': quoteRef,
          'scheduleLine': scheduleLine,
        },
      );
    } catch (_) {
      return null;
    }
  }

  /// Opens an external URL (such as the 24/7 Saudi Quran TV Makkah Live broadcast).
  static Future<bool> openExternalUrl(String url) async {
    try {
      final ok = await _channel.invokeMethod<bool>('openExternalUrl', {'url': url});
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Enables or disables Android Lock Task (Screen Pinning) when Prayer Lock Screen is active.
  static Future<void> setLockTaskMode(bool enabled) async {
    try {
      await _channel.invokeMethod<void>(
        'setLockTaskMode',
        {'enabled': enabled},
      );
    } catch (_) {}
  }

  /// Syncs active Wallpaper Studio theme, quote, toggles, and schedule to Android Live Wallpaper & Screensaver.
  static Future<bool> syncWallpaperConfig(Map<String, dynamic> config) async {
    try {
      final ok = await _channel.invokeMethod<bool>('syncWallpaperConfig', config);
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Opens Android System Screen Saver (DreamService) settings so user can select Sakinah Screensaver.
  static Future<String?> openAndroidScreensaverSettings() async {
    try {
      return await _channel.invokeMethod<String>('openAndroidScreensaverSettings');
    } catch (_) {
      return null;
    }
  }

  /// Keeps screen awake during full-screen Screensaver / StandBy mode (Android FLAG_KEEP_SCREEN_ON / iOS isIdleTimerDisabled).
  static Future<bool> setKeepScreenOn(bool enabled) async {
    try {
      final ok = await _channel.invokeMethod<bool>(
        'setKeepScreenOn',
        {'enabled': enabled},
      );
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Checks whether Android "Display over other apps" permission is granted for strict anti-close prayer lock.
  static Future<bool> hasOverlayPermission() async {
    try {
      final ok = await _channel.invokeMethod<bool>('hasOverlayPermission');
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Opens Android "Display over other apps" settings screen for Sakinah.
  static Future<bool> requestOverlayPermission() async {
    try {
      final ok = await _channel.invokeMethod<bool>('requestOverlayPermission');
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Opens OS App Settings screen so user can grant Camera / Photos / Notification permissions.
  static Future<bool> openAppSettings() async {
    try {
      final ok = await _channel.invokeMethod<bool>('openAppSettings');
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Opens native share sheet for sharing Quranic verses.
  static Future<bool> shareText(String text) async {
    try {
      final ok = await _channel.invokeMethod<bool>('shareText', {'text': text});
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Live compass heading stream in degrees (0..360) from native magnetometer.
  static Stream<double> compassHeadingStream() {
    try {
      return _compassChannel
          .receiveBroadcastStream()
          .map((event) => (event as num).toDouble());
    } catch (_) {
      return const Stream<double>.empty();
    }
  }
}

class NativeBridgeException implements Exception {
  const NativeBridgeException(this.message);
  final String message;

  @override
  String toString() => message;
}
