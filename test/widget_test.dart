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

  test('Kemenag offline calculator produces valid 5 daily prayer times for Jakarta', () {
    final jakarta = indonesianCities.first;
    final times = PrayerCalculator.computeKemenagOffline(
      DateTime(2026, 12, 27),
      jakarta,
    );
    expect(times.length, 5);
    final subuh = PrayerCalculator.hhmmToMinutes(times[PrayerKey.subuh]!);
    final dzuhur = PrayerCalculator.hhmmToMinutes(times[PrayerKey.dzuhur]!);
    final ashar = PrayerCalculator.hhmmToMinutes(times[PrayerKey.ashar]!);
    final maghrib = PrayerCalculator.hhmmToMinutes(times[PrayerKey.maghrib]!);
    final isya = PrayerCalculator.hhmmToMinutes(times[PrayerKey.isya]!);

    expect(subuh, lessThan(dzuhur));
    expect(dzuhur, lessThan(ashar));
    expect(ashar, lessThan(maghrib));
    expect(maghrib, lessThan(isya));
  });

  test('Qibla bearing for Jakarta is roughly WNW (~295 degrees)', () {
    final jakarta = indonesianCities.first;
    final bearing = PrayerCalculator.calculateQiblaBearing(
      jakarta.latitude,
      jakarta.longitude,
    );
    expect(bearing, greaterThan(290.0));
    expect(bearing, lessThan(300.0));
  });

  test('Prayer Lock Screen locks when active prayer has no photo and unlocks after photo proof', () async {
    final state = SakinahState(autoStartTimers: false);
    state.now = DateTime(2026, 12, 27, 13, 0); // After Dzuhur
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

  testWidgets('SakinahApp renders schedule, quotes tab, and lock overlay preview', (tester) async {
    final state = SakinahState(autoStartTimers: false);
    state.lockScreenEnabled = false;

    await tester.pumpWidget(SakinahApp(state: state));
    await tester.pump();

    expect(find.text('Sakinah'), findsOneWidget);
    expect(find.text('Jadwal Sholat Hari Ini'), findsOneWidget);

    await tester.tap(find.text("Al-Qur'an"));
    await tester.pump();
    expect(find.text("Quote Ayat Al-Qur'an"), findsOneWidget);

    state.triggerPreviewLock();
    await tester.pump();
    expect(find.text('LAYAR KUNCI PENGINGAT SHOLAT'), findsOneWidget);
  });
}
