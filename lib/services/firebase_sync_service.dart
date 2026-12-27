import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/sakinah_models.dart';
import 'native_bridge.dart';

class CloudSyncSnapshot {
  const CloudSyncSnapshot({
    required this.prayerLogs,
    required this.favoriteQuotes,
    required this.settings,
  });

  final List<PrayerLog> prayerLogs;
  final List<QuranQuote> favoriteQuotes;
  final Map<String, dynamic>? settings;
}

class FirebaseSyncService {
  FirebaseSyncService({http.Client? client}) : _client = client ?? http.Client();

  static const String projectId = 'extreme-phoenix-gtpdm';
  static const String databaseId = 'sakinah-sholat-db';
  static const String apiKey = 'AIzaSyCJuoWyEmbEJUX9Iq8LoLxOtOCaadKzHuA';
  static const String webCompanionUrl =
      'https://sakinah-sholat-764497569086.asia-southeast1.run.app';
  static const String mobileAuthUrl = '$webCompanionUrl/mobile-auth?scheme=sakinah';

  static const String _docsBase =
      'https://firestore.googleapis.com/v1/projects/$projectId/databases/$databaseId/documents';

  final http.Client _client;

  Future<CloudUserSession?> signInWithGoogle() async {
    final callback = await NativeBridge.startWebAuth(
      url: mobileAuthUrl,
      callbackScheme: 'sakinah',
    );
    if (callback == null || callback.isEmpty) return null;
    final uri = Uri.parse(callback);
    final uid = uri.queryParameters['uid'] ?? '';
    final idToken = uri.queryParameters['idToken'] ?? '';
    if (uid.isEmpty || idToken.isEmpty) return null;
    return CloudUserSession(
      uid: uid,
      email: uri.queryParameters['email'] ?? '',
      displayName: uri.queryParameters['displayName'] ?? 'Pengguna',
      idToken: idToken,
      refreshToken: uri.queryParameters['refreshToken'] ?? '',
      tokenIssuedAt: DateTime.now(),
    );
  }

  Future<CloudUserSession> ensureFreshToken(CloudUserSession session) async {
    if (!session.isTokenStale || session.refreshToken.isEmpty) return session;
    final uri = Uri.parse(
      'https://securetoken.googleapis.com/v1/token?key=$apiKey',
    );
    final res = await _client.post(
      uri,
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: 'grant_type=refresh_token&refresh_token=${Uri.encodeQueryComponent(session.refreshToken)}',
    );
    if (res.statusCode != 200) return session;
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return session.copyWith(
      idToken: (data['id_token'] ?? session.idToken).toString(),
      refreshToken: (data['refresh_token'] ?? session.refreshToken).toString(),
      tokenIssuedAt: DateTime.now(),
    );
  }

  Future<void> upsertPrayerLog(CloudUserSession session, PrayerLog log) async {
    final fresh = await ensureFreshToken(session);
    final docId = '${fresh.uid}_${log.date}_${log.prayerKey.id}';
    final uri = Uri.parse('$_docsBase/prayerLogs/$docId');
    final body = {
      'fields': {
        'ownerId': {'stringValue': fresh.uid},
        'date': {'stringValue': log.date},
        'prayerKey': {'stringValue': log.prayerKey.id},
        'status': {'stringValue': log.status},
        'completedAt': {'stringValue': log.completedAt},
        'photoDataUrl': {'stringValue': log.photoDataUrl},
        'note': {'stringValue': log.note},
        'city': {'stringValue': log.city},
        'updatedAt': {'stringValue': log.updatedAt},
      },
    };
    final res = await _client.patch(
      uri,
      headers: _authHeaders(fresh.idToken),
      body: jsonEncode(body),
    );
    if (res.statusCode >= 400) {
      throw Exception('Firestore prayerLogs sync failed (${res.statusCode})');
    }
  }

  Future<void> upsertFavoriteQuote(
    CloudUserSession session,
    QuranQuote quote,
  ) async {
    final fresh = await ensureFreshToken(session);
    final docId = '${fresh.uid}_${quote.id}';
    final uri = Uri.parse('$_docsBase/favoriteQuotes/$docId');
    final body = {
      'fields': {
        'ownerId': {'stringValue': fresh.uid},
        'quoteId': {'stringValue': quote.id},
        'surah': {'stringValue': quote.surah},
        'ayahNumber': {'stringValue': quote.ayahNumber},
        'arabic': {'stringValue': quote.arabic},
        'latin': {'stringValue': quote.latin},
        'translation': {'stringValue': quote.translation},
        'mood': {'stringValue': quote.mood},
        'savedAt': {'stringValue': DateTime.now().toUtc().toIso8601String()},
      },
    };
    final res = await _client.patch(
      uri,
      headers: _authHeaders(fresh.idToken),
      body: jsonEncode(body),
    );
    if (res.statusCode >= 400) {
      throw Exception('Firestore favoriteQuotes sync failed (${res.statusCode})');
    }
  }

  Future<void> deleteFavoriteQuote(
    CloudUserSession session,
    String quoteId,
  ) async {
    final fresh = await ensureFreshToken(session);
    final docId = '${fresh.uid}_$quoteId';
    final uri = Uri.parse('$_docsBase/favoriteQuotes/$docId');
    await _client.delete(uri, headers: _authHeaders(fresh.idToken));
  }

  Future<void> upsertUserSettings(
    CloudUserSession session, {
    required CityInfo city,
    required bool lockScreenEnabled,
    required int reminderMinutesBefore,
    required int tasbihCount,
    required int tasbihTarget,
    required String tasbihPreset,
  }) async {
    final fresh = await ensureFreshToken(session);
    final uri = Uri.parse('$_docsBase/userSettings/${fresh.uid}');
    final body = {
      'fields': {
        'ownerId': {'stringValue': fresh.uid},
        'cityName': {'stringValue': city.name},
        'latitude': {'doubleValue': city.latitude},
        'longitude': {'doubleValue': city.longitude},
        'lockScreenEnabled': {'booleanValue': lockScreenEnabled},
        'reminderMinutesBefore': {'integerValue': reminderMinutesBefore.toString()},
        'tasbihCount': {'integerValue': tasbihCount.toString()},
        'tasbihTarget': {'integerValue': tasbihTarget.toString()},
        'tasbihPreset': {'stringValue': tasbihPreset},
        'updatedAt': {'stringValue': DateTime.now().toUtc().toIso8601String()},
      },
    };
    final res = await _client.patch(
      uri,
      headers: _authHeaders(fresh.idToken),
      body: jsonEncode(body),
    );
    if (res.statusCode >= 400) {
      throw Exception('Firestore userSettings sync failed (${res.statusCode})');
    }
  }

  Future<CloudSyncSnapshot> pullAll(CloudUserSession session) async {
    final fresh = await ensureFreshToken(session);
    final logsRaw = await _runOwnerQuery(fresh, 'prayerLogs');
    final favsRaw = await _runOwnerQuery(fresh, 'favoriteQuotes');

    Map<String, dynamic>? settings;
    final settingsRes = await _client.get(
      Uri.parse('$_docsBase/userSettings/${fresh.uid}'),
      headers: _authHeaders(fresh.idToken),
    );
    if (settingsRes.statusCode == 200) {
      final decoded = jsonDecode(settingsRes.body) as Map<String, dynamic>;
      settings = _decodeFields(decoded['fields'] as Map<String, dynamic>?);
    }

    return CloudSyncSnapshot(
      prayerLogs: logsRaw.map(PrayerLog.fromJson).toList(),
      favoriteQuotes: favsRaw.map(QuranQuote.fromJson).toList(),
      settings: settings,
    );
  }

  Future<List<Map<String, dynamic>>> _runOwnerQuery(
    CloudUserSession session,
    String collectionId,
  ) async {
    final uri = Uri.parse('$_docsBase:runQuery');
    final queryBody = {
      'structuredQuery': {
        'from': [
          {'collectionId': collectionId},
        ],
        'where': {
          'fieldFilter': {
            'field': {'fieldPath': 'ownerId'},
            'op': 'EQUAL',
            'value': {'stringValue': session.uid},
          },
        },
      },
    };
    final res = await _client.post(
      uri,
      headers: _authHeaders(session.idToken),
      body: jsonEncode(queryBody),
    );
    if (res.statusCode != 200) return [];
    final list = jsonDecode(res.body) as List<dynamic>;
    final results = <Map<String, dynamic>>[];
    for (final item in list) {
      if (item is Map<String, dynamic> && item['document'] != null) {
        final doc = item['document'] as Map<String, dynamic>;
        final fields = doc['fields'] as Map<String, dynamic>?;
        if (fields != null) results.add(_decodeFields(fields));
      }
    }
    return results;
  }

  Map<String, dynamic> _decodeFields(Map<String, dynamic>? fields) {
    if (fields == null) return {};
    final out = <String, dynamic>{};
    for (final entry in fields.entries) {
      final v = entry.value as Map<String, dynamic>;
      if (v.containsKey('stringValue')) {
        out[entry.key] = v['stringValue'];
      } else if (v.containsKey('booleanValue')) {
        out[entry.key] = v['booleanValue'];
      } else if (v.containsKey('integerValue')) {
        out[entry.key] = int.tryParse(v['integerValue'].toString()) ?? 0;
      } else if (v.containsKey('doubleValue')) {
        out[entry.key] = (v['doubleValue'] as num).toDouble();
      }
    }
    return out;
  }

  Map<String, String> _authHeaders(String idToken) => {
        'Authorization': 'Bearer $idToken',
        'Content-Type': 'application/json',
      };
}
