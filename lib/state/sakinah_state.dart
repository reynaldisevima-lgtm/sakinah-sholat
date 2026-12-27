import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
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
  static const _kLockEnabledKey = 'sakinah_lock_enabled';
  static const _kReminderMinsKey = 'sakinah_reminder_mins';
  static const _kLogsKey = 'sakinah_prayer_logs';
  static const _kFavsKey = 'sakinah_favorite_quotes';
  static const _kTasbihCountKey = 'sakinah_tasbih_count';
  static const _kTasbihPresetKey = 'sakinah_tasbih_preset';
  static const _kSessionKey = 'sakinah_cloud_session';

  CityInfo city = indonesianCities.first;
  Map<PrayerKey, String> prayerTimes = PrayerCalculator.computeKemenagOffline(
    DateTime.now(),
    indonesianCities.first,
  );
  String prayerSource = 'Kalkulasi Kemenag RI';
  String hijriDate = '';

  bool lockScreenEnabled = true;
  int reminderMinutesBefore = 10;
  DateTime? snoozeUntil;
  bool forcePreviewLock = false;

  String selectedMood = 'semua';
  int currentQuoteIndex = DateTime.now().day % quranQuotes.length;

  String tasbihPresetId = dzikirPresets.first.id;
  int tasbihCount = 0;
  double compassHeading = 0;

  final Map<String, PrayerLog> _prayerLogs = {};
  final Map<String, QuranQuote> _favoriteQuotes = {};

  CloudUserSession? userSession;
  bool isSyncing = false;
  String? statusMessage;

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

  PrayerLog? logForToday(PrayerKey key) {
    final dateKey = PrayerCalculator.formatDateKey(now);
    return _prayerLogs['${dateKey}_${key.id}'];
  }

  /// Most recent prayer whose time has arrived today (null before Subuh).
  PrayerKey? get currentActivePrayer {
    final nowMins = now.hour * 60 + now.minute;
    PrayerKey? active;
    for (final key in PrayerKey.values) {
      final mins = PrayerCalculator.hhmmToMinutes(prayerTimes[key] ?? '00:00');
      if (nowMins >= mins) {
        active = key;
      }
    }
    return active;
  }

  ({PrayerKey key, String time, Duration remaining}) get nextPrayerInfo {
    final nowSecs = now.hour * 3600 + now.minute * 60 + now.second;
    for (final key in PrayerKey.values) {
      final timeStr = prayerTimes[key] ?? '00:00';
      final mins = PrayerCalculator.hhmmToMinutes(timeStr);
      final targetSecs = mins * 60;
      if (targetSecs > nowSecs) {
        return (
          key: key,
          time: timeStr,
          remaining: Duration(seconds: targetSecs - nowSecs),
        );
      }
    }
    final subuhTime = prayerTimes[PrayerKey.subuh] ?? '04:30';
    final subuhSecs =
        (PrayerCalculator.hhmmToMinutes(subuhTime) + 24 * 60) * 60;
    return (
      key: PrayerKey.subuh,
      time: subuhTime,
      remaining: Duration(seconds: subuhSecs - nowSecs),
    );
  }

  /// True when the Prayer Lock Screen must lock the app until a prayer photo is attached.
  bool get shouldShowPrayerLock {
    if (forcePreviewLock) return true;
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
      if (log.isDone) {
        countsByDate[log.date] = (countsByDate[log.date] ?? 0) + 1;
      }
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
    final savedCity = prefs.getString(_kCityKey);
    if (savedCity != null) {
      city = indonesianCities.firstWhere(
        (c) => c.name == savedCity,
        orElse: () => indonesianCities.first,
      );
    }
    lockScreenEnabled = prefs.getBool(_kLockEnabledKey) ?? true;
    reminderMinutesBefore = prefs.getInt(_kReminderMinsKey) ?? 10;
    tasbihCount = prefs.getInt(_kTasbihCountKey) ?? 0;
    tasbihPresetId = prefs.getString(_kTasbihPresetKey) ?? dzikirPresets.first.id;

    final logsRaw = prefs.getString(_kLogsKey);
    if (logsRaw != null && logsRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(logsRaw) as List<dynamic>;
        for (final item in decoded) {
          final log = PrayerLog.fromJson(item as Map<String, dynamic>);
          _prayerLogs[log.localKey()] = log;
        }
      } catch (_) {}
    }

    final favsRaw = prefs.getString(_kFavsKey);
    if (favsRaw != null && favsRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(favsRaw) as List<dynamic>;
        for (final item in decoded) {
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
    await prefs.setString(_kCityKey, city.name);
    await prefs.setBool(_kLockEnabledKey, lockScreenEnabled);
    await prefs.setInt(_kReminderMinsKey, reminderMinutesBefore);
    await prefs.setInt(_kTasbihCountKey, tasbihCount);
    await prefs.setString(_kTasbihPresetKey, tasbihPresetId);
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

  Future<void> refreshPrayerTimes() async {
    final result = await PrayerCalculator.fetchForCity(now, city);
    prayerTimes = result.times;
    prayerSource = result.source;
    hijriDate = result.hijriDate;
    notifyListeners();
    await scheduleLocalNotifications();
  }

  Future<bool> scheduleLocalNotifications() async {
    final items = PrayerKey.values.map((key) {
      final hhmm = prayerTimes[key] ?? '05:00';
      final parts = hhmm.split(':');
      return {
        'id': key.index + 101,
        'key': key.id,
        'title': 'Waktunya Sholat ${key.label}',
        'body':
            'Waktu ${key.label} (${city.name}) telah tiba. Tunaikan sholat dan lampirkan foto bukti sholat di Sakinah.',
        'hour': int.tryParse(parts[0]) ?? 5,
        'minute': int.tryParse(parts[1]) ?? 0,
      };
    }).toList();
    return NativeBridge.schedulePrayerNotifications(items);
  }

  Future<void> selectCity(CityInfo newCity) async {
    city = newCity;
    await _persistLocal();
    await refreshPrayerTimes();
    await _syncSettingsIfSignedIn();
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
    if (tasbihCount % 5 == 0) {
      await _syncSettingsIfSignedIn();
    }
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
      if (session == null) {
        return 'Login Google dibatalkan.';
      }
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
        if (s['tasbihCount'] is int) {
          tasbihCount = s['tasbihCount'] as int;
        }
        if (s['tasbihPreset'] is String && (s['tasbihPreset'] as String).isNotEmpty) {
          tasbihPresetId = s['tasbihPreset'] as String;
        }
      }
      await _persistLocal();
    } catch (_) {
      // Keep local data intact if offline.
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
