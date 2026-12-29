import 'dart:convert';
import 'dart:typed_data';

enum PrayerKey {
  subuh('subuh', 'Subuh', 'الفجر'),
  dzuhur('dzuhur', 'Dzuhur', 'الظهر'),
  ashar('ashar', 'Ashar', 'العصر'),
  maghrib('maghrib', 'Maghrib', 'المغرب'),
  isya('isya', 'Isya', 'العشاء');

  const PrayerKey(this.id, this.label, this.arabic);

  final String id;
  final String label;
  final String arabic;

  static PrayerKey fromId(String id) {
    return PrayerKey.values.firstWhere(
      (e) => e.id == id,
      orElse: () => PrayerKey.subuh,
    );
  }
}

class CityInfo {
  const CityInfo({
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.tzOffsetHours,
  });

  final String name;
  final double latitude;
  final double longitude;
  final int tzOffsetHours;

  Map<String, dynamic> toJson() => {
        'name': name,
        'latitude': latitude,
        'longitude': longitude,
        'tzOffsetHours': tzOffsetHours,
      };

  factory CityInfo.fromJson(Map<String, dynamic> json) {
    return CityInfo(
      name: (json['name'] ?? 'Lokasi Anda').toString(),
      latitude: (json['latitude'] as num?)?.toDouble() ?? -6.2088,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 106.8456,
      tzOffsetHours: (json['tzOffsetHours'] as num?)?.round() ?? 7,
    );
  }
}

class QuranQuote {
  const QuranQuote({
    required this.id,
    required this.surah,
    required this.ayahNumber,
    required this.arabic,
    required this.latin,
    required this.translation,
    required this.mood,
  });

  final String id;
  final String surah;
  final String ayahNumber;
  final String arabic;
  final String latin;
  final String translation;
  final String mood;

  String get reference => 'QS. $surah: $ayahNumber';

  Map<String, dynamic> toJson() => {
        'id': id,
        'surah': surah,
        'ayahNumber': ayahNumber,
        'arabic': arabic,
        'latin': latin,
        'translation': translation,
        'mood': mood,
      };

  factory QuranQuote.fromJson(Map<String, dynamic> json) {
    return QuranQuote(
      id: (json['quoteId'] ?? json['id'] ?? '').toString(),
      surah: (json['surah'] ?? '').toString(),
      ayahNumber: (json['ayahNumber'] ?? '').toString(),
      arabic: (json['arabic'] ?? '').toString(),
      latin: (json['latin'] ?? '').toString(),
      translation: (json['translation'] ?? '').toString(),
      mood: (json['mood'] ?? 'tenang').toString(),
    );
  }
}

class DzikirPreset {
  const DzikirPreset({
    required this.id,
    required this.label,
    required this.arabic,
    required this.meaning,
    required this.target,
  });

  final String id;
  final String label;
  final String arabic;
  final String meaning;
  final int target;
}

class PrayerLog {
  const PrayerLog({
    required this.date,
    required this.prayerKey,
    required this.status,
    required this.completedAt,
    required this.photoDataUrl,
    required this.note,
    required this.city,
    required this.updatedAt,
  });

  final String date; // YYYY-MM-DD
  final PrayerKey prayerKey;
  final String status; // completed | udzur | pending
  final String completedAt;
  final String photoDataUrl;
  final String note;
  final String city;
  final String updatedAt;

  static final Map<String, Uint8List> _decodedCache = <String, Uint8List>{};

  bool get isDone => status == 'completed' || status == 'udzur';
  bool get hasPhoto => photoDataUrl.startsWith('data:image/');

  Uint8List? decodePhotoBytes() {
    if (!hasPhoto) return null;
    final cached = _decodedCache[photoDataUrl];
    if (cached != null) return cached;
    final comma = photoDataUrl.indexOf(',');
    if (comma < 0) return null;
    try {
      final bytes = base64Decode(photoDataUrl.substring(comma + 1));
      if (_decodedCache.length >= 60) {
        _decodedCache.remove(_decodedCache.keys.first);
      }
      _decodedCache[photoDataUrl] = bytes;
      return bytes;
    } catch (_) {
      return null;
    }
  }

  String localKey() => '${date}_${prayerKey.id}';

  Map<String, dynamic> toJson() => {
        'date': date,
        'prayerKey': prayerKey.id,
        'status': status,
        'completedAt': completedAt,
        'photoDataUrl': photoDataUrl,
        'note': note,
        'city': city,
        'updatedAt': updatedAt,
      };

  factory PrayerLog.fromJson(Map<String, dynamic> json) {
    return PrayerLog(
      date: (json['date'] ?? '').toString(),
      prayerKey: PrayerKey.fromId((json['prayerKey'] ?? 'subuh').toString()),
      status: (json['status'] ?? 'pending').toString(),
      completedAt: (json['completedAt'] ?? '').toString(),
      photoDataUrl: (json['photoDataUrl'] ?? '').toString(),
      note: (json['note'] ?? '').toString(),
      city: (json['city'] ?? 'Jakarta').toString(),
      updatedAt: (json['updatedAt'] ?? '').toString(),
    );
  }
}

class CloudUserSession {
  const CloudUserSession({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.idToken,
    required this.refreshToken,
    required this.tokenIssuedAt,
  });

  final String uid;
  final String email;
  final String displayName;
  final String idToken;
  final String refreshToken;
  final DateTime tokenIssuedAt;

  bool get isTokenStale =>
      DateTime.now().difference(tokenIssuedAt).inMinutes >= 50;

  CloudUserSession copyWith({
    String? idToken,
    String? refreshToken,
    DateTime? tokenIssuedAt,
  }) {
    return CloudUserSession(
      uid: uid,
      email: email,
      displayName: displayName,
      idToken: idToken ?? this.idToken,
      refreshToken: refreshToken ?? this.refreshToken,
      tokenIssuedAt: tokenIssuedAt ?? this.tokenIssuedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'email': email,
        'displayName': displayName,
        'idToken': idToken,
        'refreshToken': refreshToken,
        'tokenIssuedAt': tokenIssuedAt.toIso8601String(),
      };

  factory CloudUserSession.fromJson(Map<String, dynamic> json) {
    return CloudUserSession(
      uid: (json['uid'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      displayName: (json['displayName'] ?? 'Pengguna').toString(),
      idToken: (json['idToken'] ?? '').toString(),
      refreshToken: (json['refreshToken'] ?? '').toString(),
      tokenIssuedAt:
          DateTime.tryParse((json['tokenIssuedAt'] ?? '').toString()) ??
              DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}
