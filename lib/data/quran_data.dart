import 'package:flutter/material.dart';

import '../models/sakinah_models.dart';

class SunnahHabit {
  const SunnahHabit({required this.id, required this.label, required this.desc});
  final String id;
  final String label;
  final String desc;
}

class DoaItem {
  const DoaItem({
    required this.title,
    required this.category,
    required this.arabic,
    required this.latin,
    required this.translation,
  });
  final String title;
  final String category;
  final String arabic;
  final String latin;
  final String translation;
}

class MahfudzotItem {
  const MahfudzotItem({
    required this.arabic,
    required this.latin,
    required this.translation,
    required this.author,
  });
  final String arabic;
  final String latin;
  final String translation;
  final String author;
}

class AsmaItem {
  const AsmaItem({
    required this.num,
    required this.arabic,
    required this.latin,
    required this.meaning,
  });
  final int num;
  final String arabic;
  final String latin;
  final String meaning;
}

class WallpaperThemePreset {
  const WallpaperThemePreset({
    required this.id,
    required this.name,
    this.bgAssetPath,
    required this.bgTop,
    required this.bgBottom,
    required this.accent,
    required this.text,
    required this.subtext,
    required this.cardBg,
  });
  final String id;
  final String name;
  final String? bgAssetPath;
  final Color bgTop;
  final Color bgBottom;
  final Color accent;
  final Color text;
  final Color subtext;
  final Color cardBg;
}

const List<CityInfo> indonesianCities = [
  CityInfo(name: 'Jakarta', latitude: -6.2088, longitude: 106.8456, tzOffsetHours: 7),
  CityInfo(name: 'Surabaya', latitude: -7.2575, longitude: 112.7521, tzOffsetHours: 7),
  CityInfo(name: 'Bandung', latitude: -6.9175, longitude: 107.6191, tzOffsetHours: 7),
  CityInfo(name: 'Yogyakarta', latitude: -7.7956, longitude: 110.3695, tzOffsetHours: 7),
  CityInfo(name: 'Semarang', latitude: -6.9667, longitude: 110.4167, tzOffsetHours: 7),
  CityInfo(name: 'Medan', latitude: 3.5952, longitude: 98.6722, tzOffsetHours: 7),
  CityInfo(name: 'Palembang', latitude: -2.9761, longitude: 104.7754, tzOffsetHours: 7),
  CityInfo(name: 'Malang', latitude: -7.9666, longitude: 112.6326, tzOffsetHours: 7),
  CityInfo(name: 'Bogor', latitude: -6.5971, longitude: 106.8060, tzOffsetHours: 7),
  CityInfo(name: 'Depok', latitude: -6.4025, longitude: 106.7942, tzOffsetHours: 7),
  CityInfo(name: 'Tangerang', latitude: -6.1783, longitude: 106.6319, tzOffsetHours: 7),
  CityInfo(name: 'Bekasi', latitude: -6.2383, longitude: 106.9756, tzOffsetHours: 7),
  CityInfo(name: 'Makassar', latitude: -5.1477, longitude: 119.4327, tzOffsetHours: 8),
  CityInfo(name: 'Denpasar', latitude: -8.6705, longitude: 115.2126, tzOffsetHours: 8),
  CityInfo(name: 'Balikpapan', latitude: -1.2379, longitude: 116.8529, tzOffsetHours: 8),
  CityInfo(name: 'Banjarmasin', latitude: -3.3194, longitude: 114.5908, tzOffsetHours: 8),
  CityInfo(name: 'Padang', latitude: -0.9471, longitude: 100.4172, tzOffsetHours: 7),
  CityInfo(name: 'Pekanbaru', latitude: 0.5071, longitude: 101.4478, tzOffsetHours: 7),
  CityInfo(name: 'Banda Aceh', latitude: 5.5483, longitude: 95.3238, tzOffsetHours: 7),
  CityInfo(name: 'Jayapura', latitude: -2.5916, longitude: 140.6690, tzOffsetHours: 9),
];

const List<Map<String, String>> moodFilters = [
  {'key': 'semua', 'label': 'Semua'},
  {'key': 'sholat', 'label': 'Sholat'},
  {'key': 'tenang', 'label': 'Tenang'},
  {'key': 'sabar', 'label': 'Sabar'},
  {'key': 'syukur', 'label': 'Syukur'},
  {'key': 'rezeki', 'label': 'Rezeki'},
  {'key': 'semangat', 'label': 'Semangat'},
  {'key': 'taubat', 'label': 'Taubat'},
];

const List<SunnahHabit> sunnahHabits = [
  SunnahHabit(id: 'dhuha', label: 'Sholat Dhuha', desc: 'Minimal 2 rakaat di waktu pagi'),
  SunnahHabit(id: 'dzikir_pagi', label: "Dzikir Pagi (Al-Ma'tsurat)", desc: 'Penjaga hati & keberkahan pagi'),
  SunnahHabit(id: 'dzikir_petang', label: 'Dzikir Petang', desc: 'Perlindungan sore hingga malam'),
  SunnahHabit(id: 'tilawah', label: "Tilawah Al-Qur'an", desc: 'Minimal 1 halaman hari ini'),
  SunnahHabit(id: 'tahajud', label: 'Sholat Tahajud / Witir', desc: 'Qiyamullail di sepertiga malam'),
  SunnahHabit(id: 'sedekah_subuh', label: 'Sedekah Subuh', desc: 'Berbagi kebaikan di awal hari'),
];

const List<Map<String, String>> adzanSoundPresets = [
  {'id': 'mekkah', 'label': 'Adzan Mekkah (Harmonis)'},
  {'id': 'madinah', 'label': 'Adzan Madinah (Lembut)'},
  {'id': 'mishary', 'label': 'Nada Mishary Rashid'},
  {'id': 'alaqsa', 'label': 'Nada Al-Aqsa'},
  {'id': 'tvri', 'label': 'Adzan Indonesia (Klasik)'},
  {'id': 'chime', 'label': 'Alarm Lembut Sakinah'},
];

const List<WallpaperThemePreset> wallpaperThemes = [
  WallpaperThemePreset(
    id: 'live_makkah',
    name: "Live Makkah Ka'bah",
    bgAssetPath: 'assets/images/makkah_live.jpg',
    bgTop: Color(0xFF06131B),
    bgBottom: Color(0xFF102920),
    accent: Color(0xFFF7D88B),
    text: Colors.white,
    subtext: Color(0xFFE8F3EE),
    cardBg: Color(0x9E06141A),
  ),
  WallpaperThemePreset(
    id: 'emerald_masjid',
    name: 'Emerald Masjid',
    bgTop: Color(0xFF072A1F),
    bgBottom: Color(0xFF135C45),
    accent: Color(0xFFF5D792),
    text: Colors.white,
    subtext: Color(0xFFD8EFE5),
    cardBg: Color(0x1EFFFFFF),
  ),
  WallpaperThemePreset(
    id: 'malam_madinah',
    name: 'Malam Madinah',
    bgTop: Color(0xFF090F24),
    bgBottom: Color(0xFF182B4D),
    accent: Color(0xFFA3E635),
    text: Color(0xFFF8FAFC),
    subtext: Color(0xFFCBD5E1),
    cardBg: Color(0x1AFFFFFF),
  ),
  WallpaperThemePreset(
    id: 'senja_kabah',
    name: "Senja Ka'bah",
    bgTop: Color(0xFF1F1512),
    bgBottom: Color(0xFF59331D),
    accent: Color(0xFFF7C96E),
    text: Color(0xFFFFFAF2),
    subtext: Color(0xFFF2DEC2),
    cardBg: Color(0x42000000),
  ),
  WallpaperThemePreset(
    id: 'ivory_kaligrafi',
    name: 'Ivory Kaligrafi',
    bgTop: Color(0xFFF8F5EC),
    bgBottom: Color(0xFFE8DFC9),
    accent: Color(0xFF0E4D3A),
    text: Color(0xFF13261E),
    subtext: Color(0xFF4C5F57),
    cardBg: Color(0x140E4D3A),
  ),
  WallpaperThemePreset(
    id: 'hutan_sakinah',
    name: 'Hutan Sakinah',
    bgTop: Color(0xFF0C2119),
    bgBottom: Color(0xFF1D4C3B),
    accent: Color(0xFFBEF264),
    text: Color(0xFFF5FFF9),
    subtext: Color(0xFFC8E7D9),
    cardBg: Color(0x1ABEF264),
  ),
];

const List<DzikirPreset> dzikirPresets = [
  DzikirPreset(id: 'subhanallah', label: 'Subhanallah', arabic: 'سُبْحَانَ اللَّهِ', meaning: 'Maha Suci Allah', target: 33),
  DzikirPreset(id: 'alhamdulillah', label: 'Alhamdulillah', arabic: 'الْحَمْدُ لِلَّهِ', meaning: 'Segala puji bagi Allah', target: 33),
  DzikirPreset(id: 'allahuakbar', label: 'Allahu Akbar', arabic: 'اللَّهُ أَكْبَرُ', meaning: 'Allah Maha Besar', target: 33),
  DzikirPreset(id: 'istighfar', label: 'Astaghfirullah', arabic: 'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ', meaning: 'Aku memohon ampun kepada Allah Yang Maha Agung', target: 100),
  DzikirPreset(id: 'sholawat', label: 'Sholawat Nabi', arabic: 'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ', meaning: 'Ya Allah, limpahkanlah rahmat atas Nabi Muhammad', target: 33),
];

const List<DoaItem> dailyDoaList = [
  DoaItem(
    title: 'Doa Keteguhan Hati',
    category: 'Ketenangan',
    arabic: 'يَا مُقَلِّبَ الْقُلُوبِ ثَبِّتْ قَلْبِي عَلَى دِينِكَ',
    latin: "Yaa muqallibal quluub, tsabbit qalbii 'alaa diinik.",
    translation: 'Wahai Dzat yang membolak-balikkan hati, teguhkanlah hatiku di atas agama-Mu.',
  ),
  DoaItem(
    title: 'Doa Kebaikan Dunia & Akhirat',
    category: "Doa Al-Qur'an",
    arabic: 'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ',
    latin: "Rabbanaa aatinaa fid-dunyaa hasanatan wa fil-aakhirati hasanatan wa qinaa 'adzaaban-naar.",
    translation: 'Ya Tuhan kami, berilah kami kebaikan di dunia dan kebaikan di akhirat, dan lindungilah kami dari azab neraka.',
  ),
  DoaItem(
    title: 'Doa Dimudahkan Urusan',
    category: 'Aktivitas Harian',
    arabic: 'اللَّهُمَّ لَا سَهْلَ إِلَّا مَا جَعَلْتَهُ سَهْلًا وَأَنْتَ تَجْعَلُ الْحَزْنَ إِذَا شِئْتَ سَهْلًا',
    latin: "Allaahumma laa sahla illaa maa ja'altahuu sahlaa, wa anta taj'alul hazna idzaa syi'ta sahlaa.",
    translation: 'Ya Allah, tidak ada kemudahan kecuali yang Engkau buat mudah, dan Engkau menjadikan kesulitan jika Engkau kehendaki pasti menjadi mudah.',
  ),
  DoaItem(
    title: 'Doa untuk Kedua Orang Tua',
    category: 'Keluarga',
    arabic: 'رَبِّ اغْفِرْ لِي وَلِوَالِدَيَّ وَارْحَمْهُمَا كَمَا رَبَّيَانِي صَغِيرًا',
    latin: 'Rabbighfir lii wa liwaalidayya warhamhumaa kamaa rabbayaanii shaghiiraa.',
    translation: 'Ya Tuhanku, ampunilah aku dan kedua orang tuaku, dan sayangilah keduanya sebagaimana mereka menyayangiku di waktu kecil.',
  ),
  DoaItem(
    title: 'Doa Mohon Pertolongan Ibadah',
    category: 'Seputar Sholat',
    arabic: 'اللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ وَشُكْرِكَ وَحُسْنِ عِبَادَتِكَ',
    latin: "Allaahumma a'innii 'alaa dzikrika wa syukrika wa husni 'ibaadatik.",
    translation: 'Ya Allah, tolonglah aku agar selalu berdzikir kepada-Mu, bersyukur kepada-Mu, dan memperbagus ibadah kepada-Mu.',
  ),
];

const List<MahfudzotItem> mahfudzotList = [
  MahfudzotItem(
    arabic: 'مَنْ جَدَّ وَجَدَ',
    latin: 'Man jadda wajada.',
    translation: 'Barangsiapa bersungguh-sungguh, maka ia akan berhasil.',
    author: 'Mahfudzot Klasik',
  ),
  MahfudzotItem(
    arabic: 'مَنْ صَبَرَ ظَفِرَ',
    latin: 'Man shabara zhafira.',
    translation: 'Barangsiapa bersabar, maka ia akan beruntung.',
    author: 'Mahfudzot Klasik',
  ),
  MahfudzotItem(
    arabic: 'خَيْرُ النَّاسِ أَنْفَعُهُمْ لِلنَّاسِ',
    latin: "Khairun-naasi anfa'uhum lin-naas.",
    translation: 'Sebaik-baik manusia adalah yang paling bermanfaat bagi manusia lainnya.',
    author: 'HR. Ahmad',
  ),
];

const List<AsmaItem> asmaulHusnaList = [
  AsmaItem(num: 1, arabic: 'الرَّحْمَنُ', latin: 'Ar-Rahman', meaning: 'Yang Maha Pengasih'),
  AsmaItem(num: 2, arabic: 'الرَّحِيمُ', latin: 'Ar-Rahim', meaning: 'Yang Maha Penyayang'),
  AsmaItem(num: 3, arabic: 'الْمَلِكُ', latin: 'Al-Malik', meaning: 'Yang Maha Merajai'),
  AsmaItem(num: 4, arabic: 'الْقُدُّوسُ', latin: 'Al-Quddus', meaning: 'Yang Maha Suci'),
  AsmaItem(num: 5, arabic: 'السَّلَامُ', latin: 'As-Salam', meaning: 'Yang Maha Memberi Kesejahteraan'),
  AsmaItem(num: 6, arabic: 'الْمُؤْمِنُ', latin: "Al-Mu'min", meaning: 'Yang Maha Memberi Keamanan'),
  AsmaItem(num: 7, arabic: 'الْعَزِيزُ', latin: 'Al-Aziz', meaning: 'Yang Maha Perkasa'),
  AsmaItem(num: 8, arabic: 'الْغَفَّارُ', latin: 'Al-Ghaffar', meaning: 'Yang Maha Pengampun'),
  AsmaItem(num: 9, arabic: 'الرَّزَّاقُ', latin: 'Ar-Razzaq', meaning: 'Yang Maha Pemberi Rezeki'),
  AsmaItem(num: 10, arabic: 'الْفَتَّاحُ', latin: 'Al-Fattah', meaning: 'Yang Maha Pembuka Rahmat'),
  AsmaItem(num: 11, arabic: 'اللَّطِيفُ', latin: 'Al-Latif', meaning: 'Yang Maha Lembut'),
  AsmaItem(num: 12, arabic: 'الْوَدُودُ', latin: 'Al-Wadud', meaning: 'Yang Maha Mengasihi'),
];

const List<QuranQuote> quranQuotes = [
  QuranQuote(
    id: 'al-ankabut-45',
    surah: 'Al-Ankabut',
    ayahNumber: '45',
    arabic: 'إِنَّ الصَّلَاةَ تَنْهَىٰ عَنِ الْفَحْشَاءِ وَالْمُنكَرِ ۗ وَلَذِكْرُ اللَّهِ أَكْبَرُ',
    latin: "Innas-salaata tanhaa 'anil-fahsyaa'i wal-munkar, wa ladzikrullaahi akbar.",
    translation: 'Sesungguhnya sholat itu mencegah dari perbuatan keji dan mungkar. Dan ketahuilah, mengingat Allah (sholat) itu lebih besar keutamaannya.',
    mood: 'sholat',
  ),
  QuranQuote(
    id: 'al-baqarah-45',
    surah: 'Al-Baqarah',
    ayahNumber: '45',
    arabic: 'وَاسْتَعِينُوا بِالصَّبْرِ وَالصَّلَاةِ ۚ وَإِنَّهَا لَكَبِيرَةٌ إِلَّا عَلَى الْخَاشِعِينَ',
    latin: "Wasta'iinuu bis-sabri was-salaah, wa innahaa lakabiiratun illaa 'alal-khaasyi'iin.",
    translation: 'Dan mohonlah pertolongan kepada Allah dengan sabar dan sholat. Sesungguhnya yang demikian itu sungguh berat, kecuali bagi orang-orang yang khusyuk.',
    mood: 'sholat',
  ),
  QuranQuote(
    id: 'taha-14',
    surah: 'Taha',
    ayahNumber: '14',
    arabic: 'إِنَّنِي أَنَا اللَّهُ لَا إِلَٰهَ إِلَّا أَنَا فَاعْبُدْنِي وَأَقِمِ الصَّلَاةَ لِذِكْرِي',
    latin: "Innanii anallaahu laa ilaaha illaa ana fa'budnii wa aqimis-salaata lidzikrii.",
    translation: 'Sungguh, Aku ini Allah, tidak ada tuhan selain Aku, maka sembahlah Aku dan laksanakanlah sholat untuk mengingat Aku.',
    mood: 'sholat',
  ),
  QuranQuote(
    id: 'an-nisa-103',
    surah: 'An-Nisa',
    ayahNumber: '103',
    arabic: 'إِنَّ الصَّلَاةَ كَانَتْ عَلَى الْمُؤْمِنِينَ كِتَابًا مَّوْقُوتًا',
    latin: "Innas-salaata kaanat 'alal-mu'miniina kitaabam mauquutaa.",
    translation: 'Sesungguhnya sholat itu adalah kewajiban yang ditentukan waktunya atas orang-orang yang beriman.',
    mood: 'sholat',
  ),
  QuranQuote(
    id: 'ar-rad-28',
    surah: "Ar-Ra'd",
    ayahNumber: '28',
    arabic: 'أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ',
    latin: "Alaa bidzikrillaahi tatma'innul-quluub.",
    translation: 'Ingatlah, hanya dengan mengingat Allah hati menjadi tenteram.',
    mood: 'tenang',
  ),
  QuranQuote(
    id: 'at-taubah-40',
    surah: 'At-Taubah',
    ayahNumber: '40',
    arabic: 'لَا تَحْزَنْ إِنَّ اللَّهَ مَعَنَا',
    latin: "Laa tahzan innallaaha ma'anaa.",
    translation: 'Jangan engkau bersedih, sesungguhnya Allah bersama kita.',
    mood: 'tenang',
  ),
  QuranQuote(
    id: 'al-baqarah-286',
    surah: 'Al-Baqarah',
    ayahNumber: '286',
    arabic: 'لَا يُكَلِّفُ اللَّهُ نَفْسًا إِلَّا وُسْعَهَا',
    latin: "Laa yukallifullaahu nafsan illaa wus'ahaa.",
    translation: 'Allah tidak membebani seseorang melainkan sesuai dengan kesanggupannya.',
    mood: 'sabar',
  ),
  QuranQuote(
    id: 'al-baqarah-153',
    surah: 'Al-Baqarah',
    ayahNumber: '153',
    arabic: 'يَا أَيُّهَا الَّذِينَ آمَنُوا اسْتَعِينُوا بِالصَّبْرِ وَالصَّلَاةِ ۚ إِنَّ اللَّهَ مَعَ الصَّابِرِينَ',
    latin: "Yaa ayyuhalladziina aamanusta'iinuu bis-sabri was-salaah, innallaaha ma'as-saabiriin.",
    translation: 'Wahai orang-orang yang beriman! Mohonlah pertolongan kepada Allah dengan sabar dan sholat. Sungguh, Allah beserta orang-orang yang sabar.',
    mood: 'sabar',
  ),
  QuranQuote(
    id: 'ibrahim-7',
    surah: 'Ibrahim',
    ayahNumber: '7',
    arabic: 'لَئِن شَكَرْتُمْ لَأَزِيدَنَّكُمْ',
    latin: "La'in syakartum la'aziidannakum.",
    translation: 'Sesungguhnya jika kamu bersyukur, niscaya Aku akan menambah nikmat kepadamu.',
    mood: 'syukur',
  ),
  QuranQuote(
    id: 'at-talaq-2-3',
    surah: 'At-Talaq',
    ayahNumber: '2-3',
    arabic: 'وَمَن يَتَّقِ اللَّهَ يَجْعَل لَّهُ مَخْرَجًا ۝ وَيَرْزُقْهُ مِنْ حَيْثُ لَا يَحْتَسِبُ',
    latin: "Wa may yattaqillaaha yaj'al lahuu makhrajaa. Wa yarzuqhu min haitsu laa yahtasib.",
    translation: 'Barangsiapa bertakwa kepada Allah niscaya Dia akan membukakan jalan keluar baginya, dan Dia memberinya rezeki dari arah yang tidak disangka-sangkanya.',
    mood: 'rezeki',
  ),
  QuranQuote(
    id: 'al-insyirah-5-6',
    surah: 'Al-Insyirah',
    ayahNumber: '5-6',
    arabic: 'فَإِنَّ مَعَ الْعُسْرِ يُسْرًا ۝ إِنَّ مَعَ الْعُسْرِ يُسْرًا',
    latin: "Fa inna ma'al-'usri yusraa. Inna ma'al-'usri yusraa.",
    translation: 'Maka sesungguhnya beserta kesulitan ada kemudahan. Sesungguhnya beserta kesulitan itu ada kemudahan.',
    mood: 'semangat',
  ),
  QuranQuote(
    id: 'ad-duha-3-4',
    surah: 'Ad-Duha',
    ayahNumber: '3-4',
    arabic: 'مَا وَدَّعَكَ رَبُّكَ وَمَا قَلَىٰ ۝ وَلَلْآخِرَةُ خَيْرٌ لَّكَ مِنَ الْأُولَىٰ',
    latin: "Maa wadda'aka rabbuka wa maa qalaa. Wa lal-aakhiratu khairul laka minal-uulaa.",
    translation: 'Tuhanmu tidak meninggalkan engkau dan tidak pula membencimu, dan sungguh yang kemudian itu lebih baik bagimu daripada yang permulaan.',
    mood: 'semangat',
  ),
  QuranQuote(
    id: 'az-zumar-53',
    surah: 'Az-Zumar',
    ayahNumber: '53',
    arabic: 'لَا تَقْنَطُوا مِن رَّحْمَةِ اللَّهِ ۚ إِنَّ اللَّهَ يَغْفِرُ الذُّنُوبَ جَمِيعًا',
    latin: "Laa taqnatuu mir rahmatillaah, innallaaha yaghfirudz-dzunuuba jamii'aa.",
    translation: 'Janganlah kamu berputus asa dari rahmat Allah. Sesungguhnya Allah mengampuni dosa-dosa semuanya.',
    mood: 'taubat',
  ),
  QuranQuote(
    id: 'al-baqarah-186',
    surah: 'Al-Baqarah',
    ayahNumber: '186',
    arabic: 'وَإِذَا سَأَلَكَ عِبَادِي عَنِّي فَإِنِّي قَرِيبٌ ۖ أُجِيبُ دَعْوَةَ الدَّاعِ إِذَا دَعَانِ',
    latin: "Wa idzaa sa'alaka 'ibaadii 'annii fa innii qariib, ujiibu da'watad-daa'i idzaa da'aan.",
    translation: 'Dan apabila hamba-hamba-Ku bertanya kepadamu tentang Aku, maka sesungguhnya Aku dekat. Aku kabulkan permohonan orang yang berdoa apabila dia berdoa kepada-Ku.',
    mood: 'taubat',
  ),
];
