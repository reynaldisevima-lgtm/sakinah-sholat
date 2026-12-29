import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../data/quran_data.dart';
import '../models/sakinah_models.dart';
import '../services/firebase_sync_service.dart';
import '../services/native_bridge.dart';
import '../services/prayer_calculator.dart';

class SakinahState extends ChangeNotifier {
  SakinahState({
    FirebaseSyncService? syncService,
    bool autoStartTimers = true,
  }) : _syncService = syncService ?? FirebaseSyncService(),
       _autoStartTimers = autoStartTimers;

  final FirebaseSyncService _syncService;
  final bool _autoStartTimers;

  static const _kCityKey = 'sakinah_city';
  static const _kCityJsonKey = 'sakinah_city_json';
  static const _kAutoLocationKey = 'sakinah_auto_location';
  static const _kDarkModeKey = 'sakinah_dark_mode';
  static const _kLockEnabledKey = 'sakinah_lock_enabled';
  static const _kLockOnboardedKey = 'sakinah_lock_onboarded';
  static const _kWpThemeKey = 'sakinah_wp_theme';
  static const _kWpQuoteKey = 'sakinah_wp_quote';
  static const _kWpShowScheduleKey = 'sakinah_wp_show_schedule';
  static const _kWpShowDateKey = 'sakinah_wp_show_date';
  static const _kWpShowArabicKey = 'sakinah_wp_show_arabic';
  static const _kAlarmEnabledKey = 'sakinah_alarm_enabled';
  static const _kAdzanSoundKey = 'sakinah_adzan_sound';
  static const _kReminderMinsKey = 'sakinah_reminder_mins';
  static const _kSunnahKey = 'sakinah_sunnah_done';
  static const _kKhatamSlotsKey = 'sakinah_khatam_slots';
  static const _kLastReadKey = 'sakinah_last_read';
  static const _kLogsKey = 'sakinah_prayer_logs';
  static const _kFavsKey = 'sakinah_favorite_quotes';
  static const _kTasbihCountKey = 'sakinah_tasbih_count';
  static const _kTasbihPresetKey = 'sakinah_tasbih_preset';
  static const _kSessionKey = 'sakinah_cloud_session';

  bool darkMode = false;
  bool lockOnboardingShown = true;
  bool autoLocationEnabled = true;
  bool isDetectingLocation = false;
  String locationModeLabel = 'GPS Otomatis';
  CityInfo city = indonesianCities.first;
  Map<PrayerKey, String> prayerTimes = PrayerCalculator.computeKemenagOffline(
    DateTime.now(),
    indonesianCities.first,
  );
  String imsakTime = '04:04';
  String terbitTime = '05:36';
  String dhuhaTime = '06:01';
  String tahajudTime = '02:30';
  String prayerSource = 'Kalkulasi Kemenag RI';
  String hijriDate = '';

  bool lockScreenEnabled = true;
  bool alarmEnabled = true;
  int reminderMinutesBefore = 10;
  String selectedAdzanSound = adzanSoundPresets.first['id']!;
  final Map<PrayerKey, bool> alarmEnabledMap = {
    for (final k in PrayerKey.values) k: true,
  };
  DateTime? snoozeUntil;
  bool forcePreviewLock = false;

  String selectedMood = 'semua';
  int currentQuoteIndex = DateTime.now().day % quranQuotes.length;
  String wallpaperThemeId = wallpaperThemes.first.id;
  String wallpaperQuoteId = quranQuotes.first.id;
  bool wpShowSchedule = true;
  bool wpShowDate = true;
  bool wpShowArabic = true;

  final Set<String> sunnahDoneIds = {};
  final Set<String> khatamSlotsDone = {};
  int lastReadSurah = 1;
  String lastReadSurahName = 'Al-Fatihah';
  int lastReadAyah = 1;
  int lastReadJuz = 1;
  String tasbihPresetId = dzikirPresets.first.id;
  int tasbihCount = 0;
  double compassHeading = 0;

  final Map<String, PrayerLog> _prayerLogs = {};
  final Map<String, QuranQuote> _favoriteQuotes = {};

  CloudUserSession? userSession;
  bool isSyncing = false;

  Timer? _clockTimer;
  StreamSubscription<double>? _compassSub;
  DateTime now = DateTime.now();

  List<PrayerLog> get allPrayerLogs => _prayerLogs.values.toList();
  List<QuranQuote> get favoriteQuotes => _favoriteQuotes.values.toList();
  bool isFavorite(String quoteId) => _favoriteQuotes.containsKey(quoteId);

  DzikirPreset get activeDzikir => dzikirPresets.firstWhere(
        (d) => d.id == tasbihPresetId,
        orElse: () => dzikirPresets.first,
      );

  WallpaperThemePreset get activeWallpaperTheme => wallpaperThemes.firstWhere(
        (t) => t.id == wallpaperThemeId,
        orElse: () => wallpaperThemes.first,
      );

  QuranQuote get activeWallpaperQuote => quranQuotes.firstWhere(
        (q) => q.id == wallpaperQuoteId,
        orElse: () => quranQuotes.first,
      );

  List<QuranQuote> get filteredQuotes {
    if (selectedMood == 'semua') return quranQuotes;
    return quranQuotes.where((q) => q.mood == selectedMood).toList();
  }

  QuranQuote get currentQuote {
    final pool = filteredQuotes;
    if (pool.isEmpty) return quranQuotes.first;
    return pool[currentQuoteIndex % pool.length];
  }

  QuranQuote get dailyQuote => quranQuotes[now.day % quranQuotes.length];

  double get qiblaBearing =>
      PrayerCalculator.calculateQiblaBearing(city.latitude, city.longitude);

  int get distanceToKabahKm =>
      PrayerCalculator.calculateDistanceToKabahKm(city.latitude, city.longitude);

  PrayerLog? logForToday(PrayerKey key) {
    final dateKey = PrayerCalculator.formatDateKey(now);
    return _prayerLogs['${dateKey}_${key.id}'];
  }

  PrayerKey? get currentActivePrayer {
    final nowMins = now.hour * 60 + now.minute;
    PrayerKey? active;
    for (final key in PrayerKey.values) {
      final mins = PrayerCalculator.hhmmToMinutes(prayerTimes[key] ?? '00:00');
      if (nowMins >= mins) active = key;
    }
    return active;
  }

  ({PrayerKey key, String time, Duration remaining, double progress}) get nextPrayerInfo {
    final nowSecs = now.hour * 3600 + now.minute * 60 + now.second;
    var prevSecs = 0;
    for (final key in PrayerKey.values) {
      final timeStr = prayerTimes[key] ?? '00:00';
      final targetSecs = PrayerCalculator.hhmmToMinutes(timeStr) * 60;
      if (targetSecs > nowSecs) {
        final span = (targetSecs - prevSecs).clamp(60, 86400);
        final rem = targetSecs - nowSecs;
        return (
          key: key,
          time: timeStr,
          remaining: Duration(seconds: rem),
          progress: (1.0 - rem / span).clamp(0.05, 1.0),
        );
      }
      prevSecs = targetSecs;
    }
    final subuhTime = prayerTimes[PrayerKey.subuh] ?? '04:30';
    final subuhSecs = (PrayerCalculator.hhmmToMinutes(subuhTime) + 24 * 60) * 60;
    final rem = subuhSecs - nowSecs;
    final span = (subuhSecs - prevSecs).clamp(60, 86400);
    return (
      key: PrayerKey.subuh,
      time: subuhTime,
      remaining: Duration(seconds: rem),
      progress: (1.0 - rem / span).clamp(0.05, 1.0),
    );
  }

  bool get shouldShowPrayerLock {
    if (forcePreviewLock) return true;
    if (!lockOnboardingShown) return false;
    if (!lockScreenEnabled) return false;
    final active = currentActivePrayer;
    if (active == null) return false;
    final log = logForToday(active);
    if (log != null && log.isDone) return false;
    if (snoozeUntil != null && now.isBefore(snoozeUntil!)) return false;
    return true;
  }

  PrayerKey get lockTargetPrayer => currentActivePrayer ?? PrayerKey.subuh;

  int get todayCompletedCount {
    final dateKey = PrayerCalculator.formatDateKey(now);
    return PrayerKey.values.where((k) {
      final l = _prayerLogs['${dateKey}_${k.id}'];
      return l != null && l.isDone;
    }).length;
  }

  int get totalPhotoProofs =>
      _prayerLogs.values.where((l) => l.status == 'completed' && l.hasPhoto).length;

  int get istiqomahStreakDays {
    final countsByDate = <String, int>{};
    for (final log in _prayerLogs.values) {
      if (log.isDone) countsByDate[log.date] = (countsByDate[log.date] ?? 0) + 1;
    }
    var streak = 0;
    var cursor = DateTime(now.year, now.month, now.day);
    for (var i = 0; i < 365; i++) {
      final key = PrayerCalculator.formatDateKey(cursor);
      if ((countsByDate[key] ?? 0) >= 5) {
        streak++;
        cursor = cursor.subtract(const Duration(days: 1));
      } else if (i == 0) {
        cursor = cursor.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return streak;
  }

  int completedCountForDate(DateTime date) {
    final key = PrayerCalculator.formatDateKey(date);
    return PrayerKey.values.where((p) {
      final l = _prayerLogs['${key}_${p.id}'];
      return l != null && l.isDone;
    }).length;
  }

  Future<void> init() async {
    await _loadLocal();
    await refreshPrayerTimes();

    if (_autoStartTimers) {
      _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        now = DateTime.now();
        notifyListeners();
      });
      _compassSub = NativeBridge.compassHeadingStream().listen((heading) {
        compassHeading = heading;
        notifyListeners();
      });
      if (autoLocationEnabled) {
        unawaited(detectCurrentLocation(silent: true));
      }
    }

    if (userSession != null) {
      unawaited(syncFromCloud());
    }
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _compassSub?.cancel();
    super.dispose();
  }

  Future<void> _loadLocal() async {
    final prefs = await SharedPreferences.getInstance();
    darkMode = prefs.getBool(_kDarkModeKey) ?? false;
    autoLocationEnabled = prefs.getBool(_kAutoLocationKey) ?? true;
    locationModeLabel = autoLocationEnabled ? 'GPS Otomatis' : 'Dipilih Manual';

    final savedCityJson = prefs.getString(_kCityJsonKey);
    if (savedCityJson != null && savedCityJson.isNotEmpty) {
      try {
        city = CityInfo.fromJson(
          jsonDecode(savedCityJson) as Map<String, dynamic>,
        );
      } catch (_) {}
    } else {
      final savedCity = prefs.getString(_kCityKey);
      if (savedCity != null) {
        city = indonesianCities.firstWhere(
          (c) => c.name == savedCity,
          orElse: () => indonesianCities.first,
        );
      }
    }
    lockScreenEnabled = prefs.getBool(_kLockEnabledKey) ?? true;
    lockOnboardingShown = prefs.getBool(_kLockOnboardedKey) ?? false;
    wallpaperThemeId = prefs.getString(_kWpThemeKey) ?? wallpaperThemes.first.id;
    wallpaperQuoteId = prefs.getString(_kWpQuoteKey) ?? quranQuotes.first.id;
    wpShowSchedule = prefs.getBool(_kWpShowScheduleKey) ?? true;
    wpShowDate = prefs.getBool(_kWpShowDateKey) ?? true;
    wpShowArabic = prefs.getBool(_kWpShowArabicKey) ?? true;
    alarmEnabled = prefs.getBool(_kAlarmEnabledKey) ?? true;
    selectedAdzanSound =
        prefs.getString(_kAdzanSoundKey) ?? adzanSoundPresets.first['id']!;
    reminderMinutesBefore = prefs.getInt(_kReminderMinsKey) ?? 10;
    tasbihCount = prefs.getInt(_kTasbihCountKey) ?? 0;
    tasbihPresetId = prefs.getString(_kTasbihPresetKey) ?? dzikirPresets.first.id;
    sunnahDoneIds
      ..clear()
      ..addAll(prefs.getStringList(_kSunnahKey) ?? const []);
    khatamSlotsDone
      ..clear()
      ..addAll(prefs.getStringList(_kKhatamSlotsKey) ?? const []);
    final lastReadRaw = prefs.getString(_kLastReadKey);
    if (lastReadRaw != null && lastReadRaw.isNotEmpty) {
      try {
        final lr = jsonDecode(lastReadRaw) as Map<String, dynamic>;
        lastReadSurah = (lr['surah'] as num?)?.toInt() ?? 1;
        lastReadSurahName = (lr['surahName'] ?? 'Al-Fatihah').toString();
        lastReadAyah = (lr['ayah'] as num?)?.toInt() ?? 1;
        lastReadJuz = (lr['juz'] as num?)?.toInt() ?? 1;
      } catch (_) {}
    }

    final logsRaw = prefs.getString(_kLogsKey);
    if (logsRaw != null && logsRaw.isNotEmpty) {
      try {
        for (final item in jsonDecode(logsRaw) as List<dynamic>) {
          final log = PrayerLog.fromJson(item as Map<String, dynamic>);
          _prayerLogs[log.localKey()] = log;
        }
      } catch (_) {}
    }

    final favsRaw = prefs.getString(_kFavsKey);
    if (favsRaw != null && favsRaw.isNotEmpty) {
      try {
        for (final item in jsonDecode(favsRaw) as List<dynamic>) {
          final q = QuranQuote.fromJson(item as Map<String, dynamic>);
          _favoriteQuotes[q.id] = q;
        }
      } catch (_) {}
    }

    final sessionRaw = prefs.getString(_kSessionKey);
    if (sessionRaw != null && sessionRaw.isNotEmpty) {
      try {
        userSession = CloudUserSession.fromJson(
          jsonDecode(sessionRaw) as Map<String, dynamic>,
        );
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> _persistLocal() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kDarkModeKey, darkMode);
    await prefs.setBool(_kAutoLocationKey, autoLocationEnabled);
    await prefs.setString(_kCityKey, city.name);
    await prefs.setString(_kCityJsonKey, jsonEncode(city.toJson()));
    await prefs.setBool(_kLockEnabledKey, lockScreenEnabled);
    await prefs.setBool(_kLockOnboardedKey, lockOnboardingShown);
    await prefs.setString(_kWpThemeKey, wallpaperThemeId);
    await prefs.setString(_kWpQuoteKey, wallpaperQuoteId);
    await prefs.setBool(_kWpShowScheduleKey, wpShowSchedule);
    await prefs.setBool(_kWpShowDateKey, wpShowDate);
    await prefs.setBool(_kWpShowArabicKey, wpShowArabic);
    await prefs.setBool(_kAlarmEnabledKey, alarmEnabled);
    await prefs.setString(_kAdzanSoundKey, selectedAdzanSound);
    await prefs.setInt(_kReminderMinsKey, reminderMinutesBefore);
    await prefs.setInt(_kTasbihCountKey, tasbihCount);
    await prefs.setString(_kTasbihPresetKey, tasbihPresetId);
    await prefs.setStringList(_kSunnahKey, sunnahDoneIds.toList());
    await prefs.setStringList(_kKhatamSlotsKey, khatamSlotsDone.toList());
    await prefs.setString(
      _kLastReadKey,
      jsonEncode({
        'surah': lastReadSurah,
        'surahName': lastReadSurahName,
        'ayah': lastReadAyah,
        'juz': lastReadJuz,
      }),
    );
    await prefs.setString(
      _kLogsKey,
      jsonEncode(_prayerLogs.values.map((e) => e.toJson()).toList()),
    );
    await prefs.setString(
      _kFavsKey,
      jsonEncode(_favoriteQuotes.values.map((e) => e.toJson()).toList()),
    );
    if (userSession != null) {
      await prefs.setString(_kSessionKey, jsonEncode(userSession!.toJson()));
    } else {
      await prefs.remove(_kSessionKey);
    }
  }

  // --- Ramadhan 30-Juz Khatam Tracker (5 sholat fardhu x 4 halaman = 1 Juz/hari) ---
  String _khatamSlotKey(int juz, PrayerKey prayer) => 'j${juz}_${prayer.id}';

  bool isKhatamSlotDone(int juz, PrayerKey prayer) =>
      khatamSlotsDone.contains(_khatamSlotKey(juz, prayer));

  int juzSlotsDone(int juz) =>
      PrayerKey.values.where((p) => isKhatamSlotDone(juz, p)).length;

  bool isJuzCompleted(int juz) => juzSlotsDone(juz) == PrayerKey.values.length;

  int get completedJuzCount {
    var count = 0;
    for (var j = 1; j <= 30; j++) {
      if (isJuzCompleted(j)) count++;
    }
    return count;
  }

  int get totalKhatamSlotsDone => khatamSlotsDone.length.clamp(0, 150);

  double get khatamProgress => (totalKhatamSlotsDone / 150.0).clamp(0.0, 1.0);

  int get currentKhatamJuz {
    for (var j = 1; j <= 30; j++) {
      if (!isJuzCompleted(j)) return j;
    }
    return 30;
  }

  Future<void> toggleKhatamSlot(int juz, PrayerKey prayer) async {
    final key = _khatamSlotKey(juz, prayer);
    if (khatamSlotsDone.contains(key)) {
      khatamSlotsDone.remove(key);
    } else {
      khatamSlotsDone.add(key);
    }
    notifyListeners();
    await _persistLocal();
  }

  Future<void> toggleWholeJuz(int juz) async {
    final done = isJuzCompleted(juz);
    for (final p in PrayerKey.values) {
      final key = _khatamSlotKey(juz, p);
      if (done) {
        khatamSlotsDone.remove(key);
      } else {
        khatamSlotsDone.add(key);
      }
    }
    notifyListeners();
    await _persistLocal();
  }

  Future<String> markNextKhatamSlotDone() async {
    final juz = currentKhatamJuz;
    for (final p in PrayerKey.values) {
      final key = _khatamSlotKey(juz, p);
      if (!khatamSlotsDone.contains(key)) {
        khatamSlotsDone.add(key);
        notifyListeners();
        await _persistLocal();
        final doneInJuz = juzSlotsDone(juz);
        if (doneInJuz == 5) {
          return 'MasyaAllah! Juz $juz selesai 100% ($completedJuzCount/30 Juz Khatam Ramadhan)!';
        }
        return 'Alhamdulillah! Sesi ${p.label} Juz $juz tercatat ($doneInJuz/5 sesi = ${doneInJuz * 4} halaman).';
      }
    }
    return 'MasyaAllah! Semua 30 Juz Ramadhan telah khatam 100%!';
  }

  Future<void> resetKhatamProgress() async {
    khatamSlotsDone.clear();
    notifyListeners();
    await _persistLocal();
  }

  Future<void> setLastRead({
    required int surah,
    required String surahName,
    required int ayah,
    required int juz,
  }) async {
    lastReadSurah = surah;
    lastReadSurahName = surahName;
    lastReadAyah = ayah;
    lastReadJuz = juz;
    notifyListeners();
    await _persistLocal();
  }

  Future<void> toggleDarkMode() async {
    darkMode = !darkMode;
    notifyListeners();
    await _persistLocal();
  }

  Future<void> completeLockOnboarding({required bool enableLock}) async {
    lockOnboardingShown = true;
    lockScreenEnabled = enableLock;
    if (!enableLock) {
      forcePreviewLock = false;
      await NativeBridge.setLockTaskMode(false);
    }
    notifyListeners();
    await _persistLocal();
    await _syncSettingsIfSignedIn();
  }

  Future<void> requestStrictLockOverlayIfNeeded() async {
    final granted = await NativeBridge.hasOverlayPermission();
    if (!granted) {
      await NativeBridge.requestOverlayPermission();
    }
  }

  Future<void> syncNativeWallpaperAndScreensaver() async {
    final theme = activeWallpaperTheme;
    final quote = activeWallpaperQuote;
    final scheduleLine = PrayerKey.values
        .map((k) => '${k.label} ${prayerTimes[k] ?? '--:--'}')
        .join(' • ');
    await NativeBridge.syncWallpaperConfig({
      'themeId': theme.id,
      'bgTop': theme.bgTop.toARGB32(),
      'bgBottom': theme.bgBottom.toARGB32(),
      'accentColor': theme.accent.toARGB32(),
      'textColor': theme.text.toARGB32(),
      'subtextColor': theme.subtext.toARGB32(),
      'cardBgColor': theme.cardBg.toARGB32(),
      'city': city.name,
      'hijriDate': hijriDate,
      'quoteArabic': quote.arabic,
      'quoteTranslation': quote.translation,
      'quoteRef': quote.reference,
      'scheduleLine': scheduleLine,
      'showArabic': wpShowArabic,
      'showDate': wpShowDate,
      'showSchedule': wpShowSchedule,
    });
  }

  Future<void> refreshPrayerTimes() async {
    final result = await PrayerCalculator.fetchForCity(now, city);
    prayerTimes = result.times;
    imsakTime = result.imsak;
    terbitTime = result.terbit;
    dhuhaTime = result.dhuha;
    tahajudTime = result.tahajud;
    prayerSource = result.source;
    hijriDate = result.hijriDate;
    notifyListeners();
    await scheduleLocalNotifications();
    await syncNativeWallpaperAndScreensaver();
  }

  Future<bool> scheduleLocalNotifications() async {
    if (!alarmEnabled) {
      return NativeBridge.schedulePrayerNotifications(const []);
    }
    final items = <Map<String, dynamic>>[];
    for (final key in PrayerKey.values) {
      if (!(alarmEnabledMap[key] ?? true)) continue;
      final hhmm = prayerTimes[key] ?? '05:00';
      final minsTotal = PrayerCalculator.hhmmToMinutes(hhmm);
      final hour = (minsTotal ~/ 60) % 24;
      final minute = minsTotal % 60;

      // Exact prayer alarm
      items.add({
        'id': key.index + 101,
        'key': key.id,
        'title': 'Alarm Sholat ${key.label} (${city.name})',
        'body':
            'Waktu ${key.label} telah masuk pukul $hhmm. Tunaikan sholat dan lampirkan foto bukti sholat di Sakinah.',
        'hour': hour,
        'minute': minute,
      });

      // Optional Pre-Adzan reminder
      if (reminderMinutesBefore > 0) {
        final preMins = (minsTotal - reminderMinutesBefore + 1440) % 1440;
        items.add({
          'id': key.index + 201,
          'key': '${key.id}_pre',
          'title': '$reminderMinutesBefore menit lagi Sholat ${key.label}',
          'body': 'Bersiap wudhu untuk Sholat ${key.label} pukul $hhmm.',
          'hour': (preMins ~/ 60) % 24,
          'minute': preMins % 60,
        });
      }
    }
    return NativeBridge.schedulePrayerNotifications(items);
  }

  Future<void> setAlarmEnabled(bool val) async {
    alarmEnabled = val;
    notifyListeners();
    await _persistLocal();
    await scheduleLocalNotifications();
  }

  Future<void> setReminderMinutesBefore(int mins) async {
    reminderMinutesBefore = mins.clamp(0, 60);
    notifyListeners();
    await _persistLocal();
    await scheduleLocalNotifications();
    await _syncSettingsIfSignedIn();
  }

  Future<void> setAdzanSound(String id) async {
    selectedAdzanSound = id;
    notifyListeners();
    await _persistLocal();
  }

  Future<void> togglePrayerAlarm(PrayerKey key, bool enabled) async {
    alarmEnabledMap[key] = enabled;
    notifyListeners();
    await scheduleLocalNotifications();
  }

  void setWallpaperTheme(String themeId) {
    wallpaperThemeId = themeId;
    notifyListeners();
    unawaited(_persistLocal());
    unawaited(syncNativeWallpaperAndScreensaver());
  }

  void setWallpaperQuote(String quoteId) {
    wallpaperQuoteId = quoteId;
    notifyListeners();
    unawaited(_persistLocal());
    unawaited(syncNativeWallpaperAndScreensaver());
  }

  void updateWallpaperOptions({
    bool? showSchedule,
    bool? showDate,
    bool? showArabic,
  }) {
    if (showSchedule != null) wpShowSchedule = showSchedule;
    if (showDate != null) wpShowDate = showDate;
    if (showArabic != null) wpShowArabic = showArabic;
    notifyListeners();
    unawaited(_persistLocal());
    unawaited(syncNativeWallpaperAndScreensaver());
  }

  Future<void> toggleSunnahHabit(String id) async {
    if (sunnahDoneIds.contains(id)) {
      sunnahDoneIds.remove(id);
    } else {
      sunnahDoneIds.add(id);
    }
    notifyListeners();
    await _persistLocal();
  }

  Future<void> selectCity(CityInfo newCity) async {
    city = newCity;
    autoLocationEnabled = false;
    locationModeLabel = 'Dipilih Manual';
    notifyListeners();
    await _persistLocal();
    await refreshPrayerTimes();
    await _syncSettingsIfSignedIn();
  }

  /// Detects device location automatically: Native GPS + Geocoder first, then IP geolocation fallback.
  Future<String?> detectCurrentLocation({bool silent = false}) async {
    if (isDetectingLocation) return null;
    isDetectingLocation = true;
    notifyListeners();
    try {
      double? lat;
      double? lng;
      String detectedName = '';
      int tzOffset = DateTime.now().timeZoneOffset.inHours;
      var viaGps = false;

      // 1. Native GPS / Network location (Android & iOS)
      final nativeLoc = await NativeBridge.getCurrentLocation();
      if (nativeLoc != null &&
          nativeLoc['latitude'] is num &&
          nativeLoc['longitude'] is num) {
        lat = (nativeLoc['latitude'] as num).toDouble();
        lng = (nativeLoc['longitude'] as num).toDouble();
        detectedName = (nativeLoc['cityName'] ?? '').toString().trim();
        if (nativeLoc['tzOffsetHours'] is num) {
          tzOffset = (nativeLoc['tzOffsetHours'] as num).round();
        }
        viaGps = true;
      }

      // 2. Fallback: IP Geolocation (works without GPS permission or indoors)
      if (lat == null || lng == null) {
        final ipLoc = await _detectLocationByIp();
        if (ipLoc != null) {
          lat = ipLoc.latitude;
          lng = ipLoc.longitude;
          detectedName = ipLoc.name;
          tzOffset = ipLoc.tzOffsetHours;
        }
      }

      if (lat == null || lng == null) {
        return silent
            ? null
            : 'Lokasi belum terdeteksi. Aktifkan GPS atau pilih kota secara manual.';
      }

      if (detectedName.isEmpty) {
        detectedName = _nearestKnownCityName(lat, lng) ??
            'Lokasi Anda (${lat.toStringAsFixed(2)}, ${lng.toStringAsFixed(2)})';
      }

      city = CityInfo(
        name: detectedName,
        latitude: lat,
        longitude: lng,
        tzOffsetHours: tzOffset,
      );
      autoLocationEnabled = true;
      locationModeLabel = viaGps ? 'GPS Otomatis' : 'Lokasi Jaringan';
      await _persistLocal();
      await refreshPrayerTimes();
      await _syncSettingsIfSignedIn();
      return 'Lokasi terdeteksi: ${city.name} ($locationModeLabel)';
    } finally {
      isDetectingLocation = false;
      notifyListeners();
    }
  }

  Future<CityInfo?> _detectLocationByIp() async {
    final client = http.Client();
    try {
      final tzFallback = DateTime.now().timeZoneOffset.inHours;
      // Primary: ipwho.is (free HTTPS, no API key)
      try {
        final res = await client
            .get(Uri.parse('https://ipwho.is/'))
            .timeout(const Duration(seconds: 5));
        if (res.statusCode == 200) {
          final data = jsonDecode(res.body) as Map<String, dynamic>;
          if (data['success'] != false &&
              data['latitude'] is num &&
              data['longitude'] is num) {
            final tzObj = data['timezone'] as Map<String, dynamic>?;
            final tzSec = (tzObj?['offset'] as num?)?.toInt();
            final tzHrs = tzSec != null ? (tzSec / 3600.0).round() : tzFallback;
            final name = (data['city'] ?? data['region'] ?? '').toString().trim();
            return CityInfo(
              name: name,
              latitude: (data['latitude'] as num).toDouble(),
              longitude: (data['longitude'] as num).toDouble(),
              tzOffsetHours: tzHrs,
            );
          }
        }
      } catch (_) {}

      // Secondary fallback: ipapi.co
      try {
        final res = await client
            .get(Uri.parse('https://ipapi.co/json/'))
            .timeout(const Duration(seconds: 5));
        if (res.statusCode == 200) {
          final data = jsonDecode(res.body) as Map<String, dynamic>;
          if (data['latitude'] is num && data['longitude'] is num) {
            final name = (data['city'] ?? data['region'] ?? '').toString().trim();
            return CityInfo(
              name: name,
              latitude: (data['latitude'] as num).toDouble(),
              longitude: (data['longitude'] as num).toDouble(),
              tzOffsetHours: tzFallback,
            );
          }
        }
      } catch (_) {}
      return null;
    } finally {
      client.close();
    }
  }

  String? _nearestKnownCityName(double lat, double lng) {
    CityInfo? closest;
    double bestDist = double.infinity;
    for (final c in indonesianCities) {
      final dLat = (c.latitude - lat) * math.pi / 180.0;
      final dLng = (c.longitude - lng) * math.pi / 180.0;
      final a = math.pow(math.sin(dLat / 2), 2) +
          math.cos(lat * math.pi / 180.0) *
              math.cos(c.latitude * math.pi / 180.0) *
              math.pow(math.sin(dLng / 2), 2);
      final km = 6371.0 * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
      if (km < bestDist) {
        bestDist = km;
        closest = c;
      }
    }
    return bestDist <= 65.0 ? closest?.name : null;
  }

  Future<void> setLockScreenEnabled(bool enabled) async {
    lockScreenEnabled = enabled;
    if (!enabled) {
      forcePreviewLock = false;
      await NativeBridge.setLockTaskMode(false);
    }
    notifyListeners();
    await _persistLocal();
    await _syncSettingsIfSignedIn();
  }

  void triggerPreviewLock() {
    forcePreviewLock = true;
    snoozeUntil = null;
    notifyListeners();
  }

  void snoozeLockFor5Minutes() {
    forcePreviewLock = false;
    snoozeUntil = DateTime.now().add(const Duration(minutes: 5));
    NativeBridge.setLockTaskMode(false);
    notifyListeners();
  }

  Future<void> recordPrayerCompleted({
    required PrayerKey prayerKey,
    required String photoDataUrl,
    String note = '',
  }) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final dateKey = PrayerCalculator.formatDateKey(now);
    final log = PrayerLog(
      date: dateKey,
      prayerKey: prayerKey,
      status: 'completed',
      completedAt: nowIso,
      photoDataUrl: photoDataUrl,
      note: note.trim(),
      city: city.name,
      updatedAt: nowIso,
    );
    _prayerLogs[log.localKey()] = log;
    forcePreviewLock = false;
    snoozeUntil = null;
    await NativeBridge.setLockTaskMode(false);
    notifyListeners();
    await _persistLocal();
    if (userSession != null) {
      try {
        await _syncService.upsertPrayerLog(userSession!, log);
      } catch (_) {}
    }
  }

  Future<void> recordPrayerUdzur(PrayerKey prayerKey) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final dateKey = PrayerCalculator.formatDateKey(now);
    final log = PrayerLog(
      date: dateKey,
      prayerKey: prayerKey,
      status: 'udzur',
      completedAt: nowIso,
      photoDataUrl: '',
      note: "Udzur syar'i",
      city: city.name,
      updatedAt: nowIso,
    );
    _prayerLogs[log.localKey()] = log;
    forcePreviewLock = false;
    snoozeUntil = null;
    await NativeBridge.setLockTaskMode(false);
    notifyListeners();
    await _persistLocal();
    if (userSession != null) {
      try {
        await _syncService.upsertPrayerLog(userSession!, log);
      } catch (_) {}
    }
  }

  void selectMood(String moodKey) {
    selectedMood = moodKey;
    currentQuoteIndex = 0;
    notifyListeners();
  }

  void nextQuote() {
    currentQuoteIndex++;
    notifyListeners();
  }

  Future<void> toggleFavoriteQuote(QuranQuote quote) async {
    final existed = _favoriteQuotes.containsKey(quote.id);
    if (existed) {
      _favoriteQuotes.remove(quote.id);
    } else {
      _favoriteQuotes[quote.id] = quote;
    }
    notifyListeners();
    await _persistLocal();
    if (userSession != null) {
      try {
        if (existed) {
          await _syncService.deleteFavoriteQuote(userSession!, quote.id);
        } else {
          await _syncService.upsertFavoriteQuote(userSession!, quote);
        }
      } catch (_) {}
    }
  }

  Future<void> incrementTasbih() async {
    tasbihCount++;
    notifyListeners();
    await _persistLocal();
    if (tasbihCount % 5 == 0) await _syncSettingsIfSignedIn();
  }

  Future<void> resetTasbih() async {
    tasbihCount = 0;
    notifyListeners();
    await _persistLocal();
    await _syncSettingsIfSignedIn();
  }

  Future<void> selectTasbihPreset(String presetId) async {
    tasbihPresetId = presetId;
    notifyListeners();
    await _persistLocal();
    await _syncSettingsIfSignedIn();
  }

  Future<String> signInWithGoogle() async {
    isSyncing = true;
    notifyListeners();
    try {
      final session = await _syncService.signInWithGoogle();
      if (session == null) return 'Login Google dibatalkan.';
      userSession = session;
      await _persistLocal();
      await syncFromCloud();
      return 'Berhasil masuk sebagai ${session.email}';
    } catch (e) {
      return e.toString();
    } finally {
      isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    userSession = null;
    await _persistLocal();
    notifyListeners();
  }

  Future<void> syncFromCloud() async {
    if (userSession == null) return;
    isSyncing = true;
    notifyListeners();
    try {
      final snapshot = await _syncService.pullAll(userSession!);
      for (final log in snapshot.prayerLogs) {
        _prayerLogs[log.localKey()] = log;
      }
      for (final q in snapshot.favoriteQuotes) {
        _favoriteQuotes[q.id] = q;
      }
      final s = snapshot.settings;
      if (s != null) {
        final cityName = s['cityName']?.toString();
        if (cityName != null) {
          city = indonesianCities.firstWhere(
            (c) => c.name == cityName,
            orElse: () => city,
          );
        }
        if (s['lockScreenEnabled'] is bool) {
          lockScreenEnabled = s['lockScreenEnabled'] as bool;
        }
        if (s['reminderMinutesBefore'] is int) {
          reminderMinutesBefore = s['reminderMinutesBefore'] as int;
        }
        if (s['tasbihCount'] is int) {
          tasbihCount = s['tasbihCount'] as int;
        }
        if (s['tasbihPreset'] is String && (s['tasbihPreset'] as String).isNotEmpty) {
          tasbihPresetId = s['tasbihPreset'] as String;
        }
      }
      await _persistLocal();
    } catch (_) {
    } finally {
      isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> _syncSettingsIfSignedIn() async {
    if (userSession == null) return;
    try {
      await _syncService.upsertUserSettings(
        userSession!,
        city: city,
        lockScreenEnabled: lockScreenEnabled,
        reminderMinutesBefore: reminderMinutesBefore,
        tasbihCount: tasbihCount,
        tasbihTarget: activeDzikir.target,
        tasbihPreset: tasbihPresetId,
      );
    } catch (_) {}
  }
}
