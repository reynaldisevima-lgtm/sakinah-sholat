import 'package:flutter/services.dart';

class NativeBridge {
  static const MethodChannel _channel = MethodChannel('sakinah/native');
  static const EventChannel _compassChannel = EventChannel('sakinah/compass');

  /// Opens camera or gallery and returns a compressed JPEG data URL (data:image/jpeg;base64,...).
  /// Returns null if user canceled.
  static Future<String?> capturePrayerPhoto({required String source}) async {
    try {
      return await _channel.invokeMethod<String>(
        'capturePrayerPhoto',
        {'source': source},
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

  /// Schedules daily local notifications for all 5 prayers.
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

  /// Enables or disables Android Lock Task (Screen Pinning) when Prayer Lock Screen is active.
  static Future<void> setLockTaskMode(bool enabled) async {
    try {
      await _channel.invokeMethod<void>(
        'setLockTaskMode',
        {'enabled': enabled},
      );
    } catch (_) {
      // Unsupported on platforms without LockTask or user declined pinning.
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
