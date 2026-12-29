import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class SurahAyah {
  const SurahAyah({
    required this.number,
    required this.arabic,
    required this.latin,
    required this.translation,
  });

  final int number;
  final String arabic;
  final String latin;
  final String translation;

  Map<String, dynamic> toJson() => {
        'number': number,
        'arabic': arabic,
        'latin': latin,
        'translation': translation,
      };

  factory SurahAyah.fromJson(Map<String, dynamic> json) {
    return SurahAyah(
      number: (json['number'] as num?)?.toInt() ?? 1,
      arabic: (json['arabic'] ?? '').toString(),
      latin: (json['latin'] ?? '').toString(),
      translation: (json['translation'] ?? '').toString(),
    );
  }
}

class SurahDetail {
  const SurahDetail({
    required this.number,
    required this.name,
    required this.arabicName,
    required this.meaning,
    required this.revelation,
    required this.ayahs,
    required this.sourceLabel,
  });

  final int number;
  final String name;
  final String arabicName;
  final String meaning;
  final String revelation;
  final List<SurahAyah> ayahs;
  final String sourceLabel;

  Map<String, dynamic> toJson() => {
        'number': number,
        'name': name,
        'arabicName': arabicName,
        'meaning': meaning,
        'revelation': revelation,
        'ayahs': ayahs.map((a) => a.toJson()).toList(),
        'sourceLabel': sourceLabel,
      };

  factory SurahDetail.fromJson(Map<String, dynamic> json) {
    return SurahDetail(
      number: (json['number'] as num?)?.toInt() ?? 1,
      name: (json['name'] ?? '').toString(),
      arabicName: (json['arabicName'] ?? '').toString(),
      meaning: (json['meaning'] ?? '').toString(),
      revelation: (json['revelation'] ?? '').toString(),
      ayahs: ((json['ayahs'] as List<dynamic>?) ?? const [])
          .map((e) => SurahAyah.fromJson(e as Map<String, dynamic>))
          .toList(),
      sourceLabel: (json['sourceLabel'] ?? 'Cache Offline').toString(),
    );
  }
}

class QuranReaderService {
  static final Map<int, SurahDetail> _memCache = {};

  static Future<SurahDetail> fetchSurah(int surahNumber) async {
    final mem = _memCache[surahNumber];
    if (mem != null) return mem;

    final prefs = await SharedPreferences.getInstance();
    final cacheKey = 'sakinah_surah_v1_$surahNumber';
    final cachedRaw = prefs.getString(cacheKey);
    if (cachedRaw != null && cachedRaw.isNotEmpty) {
      try {
        final detail = SurahDetail.fromJson(
          jsonDecode(cachedRaw) as Map<String, dynamic>,
        );
        if (detail.ayahs.isNotEmpty) {
          _memCache[surahNumber] = detail;
          return detail;
        }
      } catch (_) {}
    }

    final client = http.Client();
    try {
      // Primary: EQuran.id v2 (Kemenag RI Indonesian translation + Latin + Uthmani Arabic)
      try {
        final res = await client
            .get(Uri.parse('https://equran.id/api/v2/surat/$surahNumber'))
            .timeout(const Duration(seconds: 10));
        if (res.statusCode == 200) {
          final decoded = jsonDecode(res.body) as Map<String, dynamic>;
          final data = decoded['data'] as Map<String, dynamic>?;
          final ayatList = data?['ayat'] as List<dynamic>?;
          if (data != null && ayatList != null && ayatList.isNotEmpty) {
            final detail = SurahDetail(
              number: surahNumber,
              name: (data['namaLatin'] ?? 'Surah $surahNumber').toString(),
              arabicName: (data['nama'] ?? '').toString(),
              meaning: (data['arti'] ?? '').toString(),
              revelation: (data['tempatTurun'] ?? '').toString(),
              ayahs: ayatList.map((e) {
                final m = e as Map<String, dynamic>;
                return SurahAyah(
                  number: (m['nomorAyat'] as num?)?.toInt() ?? 1,
                  arabic: (m['teksArab'] ?? '').toString(),
                  latin: (m['teksLatin'] ?? '').toString(),
                  translation: (m['teksIndonesia'] ?? '').toString(),
                );
              }).toList(),
              sourceLabel: 'Kemenag RI (EQuran.id)',
            );
            _memCache[surahNumber] = detail;
            await prefs.setString(cacheKey, jsonEncode(detail.toJson()));
            return detail;
          }
        }
      } catch (_) {}

      // Fallback: AlQuran.cloud (Uthmani + Indonesian Kemenag)
      final res2 = await client
          .get(
            Uri.parse(
              'https://api.alquran.cloud/v1/surah/$surahNumber/editions/quran-uthmani,id.indonesian',
            ),
          )
          .timeout(const Duration(seconds: 10));
      if (res2.statusCode == 200) {
        final decoded = jsonDecode(res2.body) as Map<String, dynamic>;
        final editions = decoded['data'] as List<dynamic>?;
        if (editions != null && editions.length >= 2) {
          final arEdition = editions[0] as Map<String, dynamic>;
          final idEdition = editions[1] as Map<String, dynamic>;
          final arAyahs = (arEdition['ayahs'] as List<dynamic>?) ?? const [];
          final idAyahs = (idEdition['ayahs'] as List<dynamic>?) ?? const [];
          final ayahs = <SurahAyah>[];
          for (var i = 0; i < arAyahs.length; i++) {
            final ar = arAyahs[i] as Map<String, dynamic>;
            final tr = i < idAyahs.length ? idAyahs[i] as Map<String, dynamic> : null;
            ayahs.add(
              SurahAyah(
                number: (ar['numberInSurah'] as num?)?.toInt() ?? (i + 1),
                arabic: (ar['text'] ?? '').toString(),
                latin: '',
                translation: (tr?['text'] ?? '').toString(),
              ),
            );
          }
          final detail = SurahDetail(
            number: surahNumber,
            name: (arEdition['englishName'] ?? 'Surah $surahNumber').toString(),
            arabicName: (arEdition['name'] ?? '').toString(),
            meaning: (arEdition['englishNameTranslation'] ?? '').toString(),
            revelation: arEdition['revelationType'] == 'Meccan'
                ? 'Makkiyah'
                : 'Madaniyah',
            ayahs: ayahs,
            sourceLabel: 'AlQuran.cloud',
          );
          _memCache[surahNumber] = detail;
          await prefs.setString(cacheKey, jsonEncode(detail.toJson()));
          return detail;
        }
      }
      throw Exception('Gagal memuat teks surah. Pastikan koneksi internet aktif.');
    } finally {
      client.close();
    }
  }
}
