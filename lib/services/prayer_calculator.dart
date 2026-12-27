import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;

import '../models/sakinah_models.dart';

class PrayerScheduleResult {
  const PrayerScheduleResult({
    required this.times,
    required this.imsak,
    required this.terbit,
    required this.dhuha,
    required this.tahajud,
    required this.source,
    required this.hijriDate,
  });

  final Map<PrayerKey, String> times;
  final String imsak;
  final String terbit;
  final String dhuha;
  final String tahajud;
  final String source;
  final String hijriDate;
}

class PrayerCalculator {
  /// Great-circle Qibla bearing in degrees clockwise from True North (0..360).
  static double calculateQiblaBearing(double latitude, double longitude) {
    const rad = math.pi / 180.0;
    final phi1 = latitude * rad;
    const phi2 = 21.422487 * rad;
    final deltaLambda = (39.826206 - longitude) * rad;
    final y = math.sin(deltaLambda) * math.cos(phi2);
    final x = math.cos(phi1) * math.sin(phi2) -
        math.sin(phi1) * math.cos(phi2) * math.cos(deltaLambda);
    final theta = math.atan2(y, x) * (180.0 / math.pi);
    return (theta + 360.0) % 360.0;
  }

  /// Great-circle distance in kilometers from (latitude, longitude) to Ka'bah.
  static int calculateDistanceToKabahKm(double latitude, double longitude) {
    const earthRadiusKm = 6371.0;
    const rad = math.pi / 180.0;
    final dLat = (21.422487 - latitude) * rad;
    final dLng = (39.826206 - longitude) * rad;
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(latitude * rad) *
            math.cos(21.422487 * rad) *
            math.pow(math.sin(dLng / 2), 2);
    return (earthRadiusKm * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a)))
        .round();
  }

  /// Offline Kemenag RI astronomical calculation (Fajr 20°, Isha 18°, Shafi'i Asr, +2m ihtiyati).
  static Map<PrayerKey, String> computeKemenagOffline(
    DateTime date,
    CityInfo city,
  ) {
    return computeFullKemenagOffline(date, city).times;
  }

  static PrayerScheduleResult computeFullKemenagOffline(
    DateTime date,
    CityInfo city,
  ) {
    const rad = math.pi / 180.0;
    const deg = 180.0 / math.pi;

    var y = date.year;
    var m = date.month;
    final day = date.day;
    if (m <= 2) {
      y -= 1;
      m += 12;
    }
    final a = (y / 100).floor();
    final b = 2 - a + (a / 4).floor();
    final jd = (365.25 * (y + 4716)).floor() +
        (30.6001 * (m + 1)).floor() +
        day +
        b -
        1524.5;

    final d = jd - 2451545.0;
    final g = ((357.529 + 0.98560028 * d) % 360 + 360) % 360;
    final q = ((280.459 + 0.98564736 * d) % 360 + 360) % 360;
    final l = ((q + 1.915 * math.sin(g * rad) + 0.02 * math.sin(2 * g * rad)) %
                360 +
            360) %
        360;
    final e = 23.439 - 0.00000036 * d;
    final ra = math.atan2(
            math.cos(e * rad) * math.sin(l * rad), math.cos(l * rad)) *
        deg /
        15.0;
    final decl = math.asin(math.sin(e * rad) * math.sin(l * rad)) * deg;
    final rawEqt = q / 15.0 - (((ra % 24) + 24) % 24);
    final eqt = rawEqt > 12
        ? rawEqt - 24
        : rawEqt < -12
            ? rawEqt + 24
            : rawEqt;

    final transit = 12.0 + city.tzOffsetHours - city.longitude / 15.0 - eqt;

    double hourAngle(double altDeg) {
      final cosH = (math.sin(altDeg * rad) -
              math.sin(city.latitude * rad) * math.sin(decl * rad)) /
          (math.cos(city.latitude * rad) * math.cos(decl * rad));
      final clamped = cosH.clamp(-1.0, 1.0);
      return math.acos(clamped) * deg / 15.0;
    }

    final subuh = transit - hourAngle(-20.0) + 2.0 / 60.0;
    final imsak = subuh - 10.0 / 60.0;
    final terbit = transit - hourAngle(-0.8333);
    final dhuha = terbit + 25.0 / 60.0;
    final dzuhur = transit + 2.0 / 60.0;
    final asrAlt =
        math.atan(1.0 / (1.0 + math.tan((city.latitude - decl).abs() * rad))) *
            deg;
    final ashar = transit + hourAngle(asrAlt) + 2.0 / 60.0;
    final maghrib = transit + hourAngle(-0.8333) + 2.0 / 60.0;
    final isya = transit + hourAngle(-18.0) + 2.0 / 60.0;

    return PrayerScheduleResult(
      times: {
        PrayerKey.subuh: _hoursToHHMM(subuh),
        PrayerKey.dzuhur: _hoursToHHMM(dzuhur),
        PrayerKey.ashar: _hoursToHHMM(ashar),
        PrayerKey.maghrib: _hoursToHHMM(maghrib),
        PrayerKey.isya: _hoursToHHMM(isya),
      },
      imsak: _hoursToHHMM(imsak),
      terbit: _hoursToHHMM(terbit),
      dhuha: _hoursToHHMM(dhuha),
      tahajud: '02:30',
      source: 'Kalkulasi Kemenag RI (Offline)',
      hijriDate: '',
    );
  }

  static String _hoursToHHMM(double hours) {
    final normalized = ((hours % 24) + 24) % 24;
    var totalMinutes = (normalized * 60).round();
    if (totalMinutes >= 24 * 60) totalMinutes = 24 * 60 - 1;
    final hh = (totalMinutes ~/ 60).toString().padLeft(2, '0');
    final mm = (totalMinutes % 60).toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  static int hhmmToMinutes(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length < 2) return 0;
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    return h * 60 + m;
  }

  static String formatDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static Future<PrayerScheduleResult> fetchForCity(
    DateTime date,
    CityInfo city, {
    http.Client? client,
  }) async {
    final offline = computeFullKemenagOffline(date, city);
    final httpClient = client ?? http.Client();
    final dd = date.day.toString().padLeft(2, '0');
    final mm = date.month.toString().padLeft(2, '0');
    final yyyy = date.year.toString();
    final uri = Uri.parse(
      'https://api.aladhan.com/v1/timings/$dd-$mm-$yyyy'
      '?latitude=${city.latitude}&longitude=${city.longitude}&method=20',
    );
    try {
      final response =
          await httpClient.get(uri).timeout(const Duration(seconds: 6));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final data = decoded['data'] as Map<String, dynamic>?;
        final timings = data?['timings'] as Map<String, dynamic>?;
        if (timings != null) {
          String clean(dynamic v, String fb) {
            final s = v?.toString() ?? '';
            return s.length >= 5 ? s.substring(0, 5) : fb;
          }

          final terbit = clean(timings['Sunrise'], offline.terbit);
          final dhuhaMins = hhmmToMinutes(terbit) + 25;
          final dhuha =
              '${((dhuhaMins ~/ 60) % 24).toString().padLeft(2, '0')}:${(dhuhaMins % 60).toString().padLeft(2, '0')}';

          final hijri = data?['date']?['hijri'] as Map<String, dynamic>?;
          final hijriText = hijri == null
              ? ''
              : '${hijri['day'] ?? ''} ${hijri['month']?['en'] ?? ''} ${hijri['year'] ?? ''} H'
                  .trim();
          return PrayerScheduleResult(
            times: {
              PrayerKey.subuh: clean(timings['Fajr'], offline.times[PrayerKey.subuh]!),
              PrayerKey.dzuhur: clean(timings['Dhuhr'], offline.times[PrayerKey.dzuhur]!),
              PrayerKey.ashar: clean(timings['Asr'], offline.times[PrayerKey.ashar]!),
              PrayerKey.maghrib: clean(timings['Maghrib'], offline.times[PrayerKey.maghrib]!),
              PrayerKey.isya: clean(timings['Isha'], offline.times[PrayerKey.isya]!),
            },
            imsak: clean(timings['Imsak'], offline.imsak),
            terbit: terbit,
            dhuha: dhuha,
            tahajud: '02:30',
            source: 'Kemenag RI',
            hijriDate: hijriText,
          );
        }
      }
    } catch (_) {
      // Fall back to offline calculation.
    } finally {
      if (client == null) httpClient.close();
    }
    return offline;
  }
}
