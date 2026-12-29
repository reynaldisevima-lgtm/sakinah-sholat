import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakinah_sholat/app.dart';
import 'package:sakinah_sholat/data/quran_data.dart';
import 'package:sakinah_sholat/models/sakinah_models.dart';
import 'package:sakinah_sholat/services/prayer_calculator.dart';
import 'package:sakinah_sholat/state/sakinah_state.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Kemenag offline calculator produces 5 prayers plus Imsak, Terbit, Dhuha', () {
    final jakarta = indonesianCities.first;
    final res = PrayerCalculator.computeFullKemenagOffline(
      DateTime(2026, 12, 27),
      jakarta,
    );
    expect(res.times.length, 5);
    final imsak = PrayerCalculator.hhmmToMinutes(res.imsak);
    final subuh = PrayerCalculator.hhmmToMinutes(res.times[PrayerKey.subuh]!);
    final terbit = PrayerCalculator.hhmmToMinutes(res.terbit);
    final dhuha = PrayerCalculator.hhmmToMinutes(res.dhuha);
    final dzuhur = PrayerCalculator.hhmmToMinutes(res.times[PrayerKey.dzuhur]!);
    final ashar = PrayerCalculator.hhmmToMinutes(res.times[PrayerKey.ashar]!);
    final maghrib = PrayerCalculator.hhmmToMinutes(res.times[PrayerKey.maghrib]!);
    final isya = PrayerCalculator.hhmmToMinutes(res.times[PrayerKey.isya]!);

    expect(imsak, lessThan(subuh));
    expect(subuh, lessThan(terbit));
    expect(terbit, lessThan(dhuha));
    expect(dhuha, lessThan(dzuhur));
    expect(dzuhur, lessThan(ashar));
    expect(ashar, lessThan(maghrib));
    expect(maghrib, lessThan(isya));
  });

  test('Qibla bearing and distance for Jakarta are accurate (~295 deg, ~7920 km)', () {
    final jakarta = indonesianCities.first;
    final bearing = PrayerCalculator.calculateQiblaBearing(
      jakarta.latitude,
      jakarta.longitude,
    );
    final distKm = PrayerCalculator.calculateDistanceToKabahKm(
      jakarta.latitude,
      jakarta.longitude,
    );
    expect(bearing, greaterThan(290.0));
    expect(bearing, lessThan(300.0));
    expect(distKm, greaterThan(7800));
    expect(distKm, lessThan(8050));
  });

  test('Prayer Lock Screen locks when active prayer has no photo and unlocks after photo proof', () async {
    final state = SakinahState(autoStartTimers: false);
    state.now = DateTime(2026, 12, 27, 13, 0);
    state.lockScreenEnabled = true;

    expect(state.currentActivePrayer, PrayerKey.dzuhur);
    expect(state.shouldShowPrayerLock, isTrue);

    await state.recordPrayerCompleted(
      prayerKey: PrayerKey.dzuhur,
      photoDataUrl: 'data:image/jpeg;base64,/9j/4AAQSkZJRgABAQAAAQABAAD/',
    );

    expect(state.shouldShowPrayerLock, isFalse);
    expect(state.todayCompletedCount, 1);
    expect(state.totalPhotoProofs, 1);
  });

  testWidgets('SakinahApp renders schedule, Wallpaper & Alarm studio, quotes, and lock overlay', (tester) async {
    final state = SakinahState(autoStartTimers: false);
    state.lockScreenEnabled = false;

    await tester.pumpWidget(SakinahApp(state: state));
    await tester.pump();

    expect(find.text('Sakinah'), findsOneWidget);
    expect(find.text('Jadwal Sholat Hari Ini'), findsOneWidget);

    await tester.tap(find.text('Live Makkah'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('LIVE MAKKAH'), findsOneWidget);

    await tester.tap(find.byTooltip('Tutup Mode Live Makkah'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.text('Wallpaper'));
    await tester.pump();
    expect(find.text('Studio Wallpaper Ayat & Jadwal Sholat'), findsOneWidget);

    await tester.tap(find.text("Al-Qur'an"));
    await tester.pump();
    expect(find.text("Al-Qur'an & Khatam 30 Hari"), findsOneWidget);
    expect(find.text('0 / 30 Juz Selesai'), findsOneWidget);

    await tester.tap(find.text('Quote Ayat'));
    await tester.pump();
    expect(find.text("Quote Ayat Al-Qur'an"), findsOneWidget);

    state.triggerPreviewLock();
    await tester.pump();
    expect(find.text('LAYAR KUNCI PENGINGAT SHOLAT'), findsOneWidget);
  });

  test('Ramadhan 30-Day Khatam tracker tracks 5 prayer sessions per Juz and bookmark', () async {
    final state = SakinahState(autoStartTimers: false);
    expect(state.completedJuzCount, 0);
    expect(state.currentKhatamJuz, 1);

    for (final p in PrayerKey.values) {
      await state.toggleKhatamSlot(1, p);
    }
    expect(state.isJuzCompleted(1), isTrue);
    expect(state.completedJuzCount, 1);
    expect(state.currentKhatamJuz, 2);

    await state.setLastRead(surah: 2, surahName: 'Al-Baqarah', ayah: 142, juz: 2);
    expect(state.lastReadSurah, 2);
    expect(state.lastReadAyah, 142);
  });
}
