// Sakinah curated Islamic data: Quran verses, Doa, Mahfudzot, Asmaul Husna,
// Surah offline fallback, Sunnah habits, Adzan alarm presets, Wallpaper themes,
// Indonesian cities, Kemenag RI prayer math (including Imsak/Terbit/Dhuha/Tahajud),
// and Qibla bearing + distance to Ka'bah.

export const INDONESIAN_CITIES = [
  { name: 'Jakarta', lat: -6.2088, lng: 106.8456, tz: 7 },
  { name: 'Surabaya', lat: -7.2575, lng: 112.7521, tz: 7 },
  { name: 'Bandung', lat: -6.9175, lng: 107.6191, tz: 7 },
  { name: 'Yogyakarta', lat: -7.7956, lng: 110.3695, tz: 7 },
  { name: 'Semarang', lat: -6.9667, lng: 110.4167, tz: 7 },
  { name: 'Medan', lat: 3.5952, lng: 98.6722, tz: 7 },
  { name: 'Palembang', lat: -2.9761, lng: 104.7754, tz: 7 },
  { name: 'Malang', lat: -7.9666, lng: 112.6326, tz: 7 },
  { name: 'Bogor', lat: -6.5971, lng: 106.8060, tz: 7 },
  { name: 'Depok', lat: -6.4025, lng: 106.7942, tz: 7 },
  { name: 'Tangerang', lat: -6.1783, lng: 106.6319, tz: 7 },
  { name: 'Bekasi', lat: -6.2383, lng: 106.9756, tz: 7 },
  { name: 'Makassar', lat: -5.1477, lng: 119.4327, tz: 8 },
  { name: 'Denpasar', lat: -8.6705, lng: 115.2126, tz: 8 },
  { name: 'Balikpapan', lat: -1.2379, lng: 116.8529, tz: 8 },
  { name: 'Banjarmasin', lat: -3.3194, lng: 114.5908, tz: 8 },
  { name: 'Padang', lat: -0.9471, lng: 100.4172, tz: 7 },
  { name: 'Pekanbaru', lat: 0.5071, lng: 101.4478, tz: 7 },
  { name: 'Banda Aceh', lat: 5.5483, lng: 95.3238, tz: 7 },
  { name: 'Jayapura', lat: -2.5916, lng: 140.6690, tz: 9 },
];

export const PRAYERS = [
  { key: 'subuh', label: 'Subuh', arabic: 'الفجر' },
  { key: 'dzuhur', label: 'Dzuhur', arabic: 'الظهر' },
  { key: 'ashar', label: 'Ashar', arabic: 'العصر' },
  { key: 'maghrib', label: 'Maghrib', arabic: 'المغرب' },
  { key: 'isya', label: 'Isya', arabic: 'العشاء' },
];

export const MOODS = [
  { key: 'semua', label: 'Semua' },
  { key: 'sholat', label: 'Sholat' },
  { key: 'tenang', label: 'Tenang' },
  { key: 'sabar', label: 'Sabar' },
  { key: 'syukur', label: 'Syukur' },
  { key: 'rezeki', label: 'Rezeki' },
  { key: 'semangat', label: 'Semangat' },
  { key: 'taubat', label: 'Taubat' },
];

export const SUNNAH_HABITS = [
  { id: 'dhuha', label: 'Sholat Dhuha', desc: 'Minimal 2 rakaat di waktu pagi' },
  { id: 'dzikir_pagi', label: 'Dzikir Pagi (Al-Ma\'tsurat)', desc: 'Penjaga hati & keberkahan pagi' },
  { id: 'dzikir_petang', label: 'Dzikir Petang', desc: 'Perlindungan sore hingga malam' },
  { id: 'tilawah', label: 'Tilawah Al-Qur\'an', desc: 'Minimal 1 halaman hari ini' },
  { id: 'tahajud', label: 'Sholat Tahajud / Witir', desc: 'Qiyamullail di sepertiga malam' },
  { id: 'sedekah_subuh', label: 'Sedekah Subuh', desc: 'Berbagi kebaikan di awal hari' },
];

export const ADZAN_SOUNDS = [
  { id: 'mekkah', label: 'Adzan Mekkah (Harmonis)', freqs: [293.66, 329.63, 392.0, 440.0, 392.0] },
  { id: 'madinah', label: 'Adzan Madinah (Lembut)', freqs: [261.63, 329.63, 392.0, 523.25, 392.0] },
  { id: 'mishary', label: 'Nada Mishary Rashid', freqs: [329.63, 392.0, 440.0, 493.88, 440.0] },
  { id: 'alaqsa', label: 'Nada Al-Aqsa', freqs: [277.18, 329.63, 369.99, 415.3, 369.99] },
  { id: 'tvri', label: 'Adzan Indonesia (Klasik)', freqs: [246.94, 293.66, 349.23, 392.0, 329.63] },
  { id: 'chime', label: 'Alarm Lembut Sakinah', freqs: [523.25, 659.25, 783.99, 659.25, 523.25] },
];

export const MAKKAH_LIVE_STREAMS = [
  {
    id: 'saudi_quran_1',
    label: 'Masjidil Haram (Saudi Quran TV 24/7)',
    embedUrl: 'https://www.youtube.com/embed/qXFQhMDCHZg?autoplay=1&mute=1&playsinline=1&rel=0',
    watchUrl: 'https://www.youtube.com/SaudiQuranTv/streams',
  },
  {
    id: 'makkah_hd_2',
    label: 'Makkah Live HD (Alternatif)',
    embedUrl: 'https://www.youtube.com/embed/n2-RX2XhX-U?autoplay=1&mute=1&playsinline=1&rel=0',
    watchUrl: 'https://www.youtube.com/live/n2-RX2XhX-U',
  },
  {
    id: 'ambient_kabah',
    label: 'Panorama Ka\'bah Malam (Hemat Kuota / Offline)',
    embedUrl: '',
    watchUrl: 'https://www.youtube.com/SaudiQuranTv/streams',
  },
];

export const WALLPAPER_THEMES = [
  {
    id: 'live_makkah',
    name: '🕋 Live Makkah Ka\'bah',
    bgImage: '/makkah-live.jpg',
    bgTop: '#06131b',
    bgBottom: '#102920',
    accent: '#f7d88b',
    text: '#ffffff',
    subtext: '#e8f3ee',
    cardBg: 'rgba(6, 20, 26, 0.62)',
  },
  {
    id: 'emerald_masjid',
    name: 'Emerald Masjid',
    bgTop: '#072a1f',
    bgBottom: '#135c45',
    accent: '#f5d792',
    text: '#ffffff',
    subtext: '#d8efe5',
    cardBg: 'rgba(255, 255, 255, 0.10)',
  },
  {
    id: 'malam_madinah',
    name: 'Malam Madinah',
    bgTop: '#090f24',
    bgBottom: '#182b4d',
    accent: '#a3e635',
    text: '#f8fafc',
    subtext: '#cbd5e1',
    cardBg: 'rgba(255, 255, 255, 0.09)',
  },
  {
    id: 'senja_kabah',
    name: 'Senja Ka\'bah',
    bgTop: '#1f1512',
    bgBottom: '#59331d',
    accent: '#f7c96e',
    text: '#fffaf2',
    subtext: '#f2dec2',
    cardBg: 'rgba(0, 0, 0, 0.28)',
  },
  {
    id: 'ivory_kaligrafi',
    name: 'Ivory Kaligrafi',
    bgTop: '#f8f5ec',
    bgBottom: '#e8dfc9',
    accent: '#0e4d3a',
    text: '#13261e',
    subtext: '#4c5f57',
    cardBg: 'rgba(14, 77, 58, 0.08)',
  },
  {
    id: 'hutan_sakinah',
    name: 'Hutan Sakinah',
    bgTop: '#0c2119',
    bgBottom: '#1d4c3b',
    accent: '#bef264',
    text: '#f5fff9',
    subtext: '#c8e7d9',
    cardBg: 'rgba(190, 242, 100, 0.10)',
  },
];

export const DZIKIR_PRESETS = [
  { id: 'subhanallah', label: 'Subhanallah', arabic: 'سُبْحَانَ اللَّهِ', meaning: 'Maha Suci Allah', target: 33 },
  { id: 'alhamdulillah', label: 'Alhamdulillah', arabic: 'الْحَمْدُ لِلَّهِ', meaning: 'Segala puji bagi Allah', target: 33 },
  { id: 'allahuakbar', label: 'Allahu Akbar', arabic: 'اللَّهُ أَكْبَرُ', meaning: 'Allah Maha Besar', target: 33 },
  { id: 'istighfar', label: 'Astaghfirullah', arabic: 'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ', meaning: 'Aku memohon ampun kepada Allah Yang Maha Agung', target: 100 },
  { id: 'sholawat', label: 'Sholawat Nabi', arabic: 'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ', meaning: 'Ya Allah, limpahkanlah rahmat atas Nabi Muhammad', target: 33 },
];

export const QURAN_QUOTES = [
  {
    id: 'al-ankabut-45',
    surah: 'Al-Ankabut',
    ayahNumber: '45',
    arabic: 'إِنَّ الصَّلَاةَ تَنْهَىٰ عَنِ الْفَحْشَاءِ وَالْمُنكَرِ ۗ وَلَذِكْرُ اللَّهِ أَكْبَرُ',
    latin: 'Innas-salaata tanhaa \'anil-fahsyaa\'i wal-munkar, wa ladzikrullaahi akbar.',
    translation: 'Sesungguhnya sholat itu mencegah dari perbuatan keji dan mungkar. Dan ketahuilah, mengingat Allah (sholat) itu lebih besar keutamaannya.',
    mood: 'sholat',
  },
  {
    id: 'al-baqarah-45',
    surah: 'Al-Baqarah',
    ayahNumber: '45',
    arabic: 'وَاسْتَعِينُوا بِالصَّبْرِ وَالصَّلَاةِ ۚ وَإِنَّهَا لَكَبِيرَةٌ إِلَّا عَلَى الْخَاشِعِينَ',
    latin: 'Wasta\'iinuu bis-sabri was-salaah, wa innahaa lakabiiratun illaa \'alal-khaasyi\'iin.',
    translation: 'Dan mohonlah pertolongan kepada Allah dengan sabar dan sholat. Sesungguhnya yang demikian itu sungguh berat, kecuali bagi orang-orang yang khusyuk.',
    mood: 'sholat',
  },
  {
    id: 'taha-14',
    surah: 'Taha',
    ayahNumber: '14',
    arabic: 'إِنَّنِي أَنَا اللَّهُ لَا إِلَٰهَ إِلَّا أَنَا فَاعْبُدْنِي وَأَقِمِ الصَّلَاةَ لِذِكْرِي',
    latin: 'Innanii anallaahu laa ilaaha illaa ana fa\'budnii wa aqimis-salaata lidzikrii.',
    translation: 'Sungguh, Aku ini Allah, tidak ada tuhan selain Aku, maka sembahlah Aku dan laksanakanlah sholat untuk mengingat Aku.',
    mood: 'sholat',
  },
  {
    id: 'an-nisa-103',
    surah: 'An-Nisa',
    ayahNumber: '103',
    arabic: 'إِنَّ الصَّلَاةَ كَانَتْ عَلَى الْمُؤْمِنِينَ كِتَابًا مَّوْقُوتًا',
    latin: 'Innas-salaata kaanat \'alal-mu\'miniina kitaabam mauquutaa.',
    translation: 'Sesungguhnya sholat itu adalah kewajiban yang ditentukan waktunya atas orang-orang yang beriman.',
    mood: 'sholat',
  },
  {
    id: 'ar-rad-28',
    surah: 'Ar-Ra\'d',
    ayahNumber: '28',
    arabic: 'أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ',
    latin: 'Alaa bidzikrillaahi tatma\'innul-quluub.',
    translation: 'Ingatlah, hanya dengan mengingat Allah hati menjadi tenteram.',
    mood: 'tenang',
  },
  {
    id: 'at-taubah-40',
    surah: 'At-Taubah',
    ayahNumber: '40',
    arabic: 'لَا تَحْزَنْ إِنَّ اللَّهَ مَعَنَا',
    latin: 'Laa tahzan innallaaha ma\'anaa.',
    translation: 'Jangan engkau bersedih, sesungguhnya Allah bersama kita.',
    mood: 'tenang',
  },
  {
    id: 'al-baqarah-152',
    surah: 'Al-Baqarah',
    ayahNumber: '152',
    arabic: 'فَاذْكُرُونِي أَذْكُرْكُمْ وَاشْكُرُوا لِي وَلَا تَكْفُرُونِ',
    latin: 'Fadzkuruunii adzkurkum wasykuruu lii wa laa takfuruun.',
    translation: 'Maka ingatlah kepada-Ku, Aku pun akan ingat kepadamu. Bersyukurlah kepada-Ku, dan janganlah kamu ingkar kepada-Ku.',
    mood: 'tenang',
  },
  {
    id: 'al-baqarah-286',
    surah: 'Al-Baqarah',
    ayahNumber: '286',
    arabic: 'لَا يُكَلِّفُ اللَّهُ نَفْسًا إِلَّا وُسْعَهَا',
    latin: 'Laa yukallifullaahu nafsan illaa wus\'ahaa.',
    translation: 'Allah tidak membebani seseorang melainkan sesuai dengan kesanggupannya.',
    mood: 'sabar',
  },
  {
    id: 'al-baqarah-153',
    surah: 'Al-Baqarah',
    ayahNumber: '153',
    arabic: 'يَا أَيُّهَا الَّذِينَ آمَنُوا اسْتَعِينُوا بِالصَّبْرِ وَالصَّلَاةِ ۚ إِنَّ اللَّهَ مَعَ الصَّابِرِينَ',
    latin: 'Yaa ayyuhalladziina aamanusta\'iinuu bis-sabri was-salaah, innallaaha ma\'as-saabiriin.',
    translation: 'Wahai orang-orang yang beriman! Mohonlah pertolongan kepada Allah dengan sabar dan sholat. Sungguh, Allah beserta orang-orang yang sabar.',
    mood: 'sabar',
  },
  {
    id: 'az-zumar-10',
    surah: 'Az-Zumar',
    ayahNumber: '10',
    arabic: 'إِنَّمَا يُوَفَّى الصَّابِرُونَ أَجْرَهُم بِغَيْرِ حِسَابٍ',
    latin: 'Innamaa yuwaffas-saabiruuna ajrahum bighairi hisaab.',
    translation: 'Hanya orang-orang yang bersabarlah yang disempurnakan pahalanya tanpa batas.',
    mood: 'sabar',
  },
  {
    id: 'ibrahim-7',
    surah: 'Ibrahim',
    ayahNumber: '7',
    arabic: 'لَئِن شَكَرْتُمْ لَأَزِيدَنَّكُمْ',
    latin: 'La\'in syakartum la\'aziidannakum.',
    translation: 'Sesungguhnya jika kamu bersyukur, niscaya Aku akan menambah nikmat kepadamu.',
    mood: 'syukur',
  },
  {
    id: 'an-nahl-18',
    surah: 'An-Nahl',
    ayahNumber: '18',
    arabic: 'وَإِن تَعُدُّوا نِعْمَةَ اللَّهِ لَا تُحْصُوهَا ۗ إِنَّ اللَّهَ لَغَفُورٌ رَّحِيمٌ',
    latin: 'Wa in ta\'udduu ni\'matallaahi laa tuhsuuhaa, innallaaha laghafuurur rahiim.',
    translation: 'Dan jika kamu menghitung nikmat Allah, niscaya kamu tidak akan mampu menghitungnya. Sungguh, Allah benar-benar Maha Pengampun, Maha Penyayang.',
    mood: 'syukur',
  },
  {
    id: 'at-talaq-2-3',
    surah: 'At-Talaq',
    ayahNumber: '2-3',
    arabic: 'وَمَن يَتَّقِ اللَّهَ يَجْعَل لَّهُ مَخْرَجًا ۝ وَيَرْزُقْهُ مِنْ حَيْثُ لَا يَحْتَسِبُ',
    latin: 'Wa may yattaqillaaha yaj\'al lahuu makhrajaa. Wa yarzuqhu min haitsu laa yahtasib.',
    translation: 'Barangsiapa bertakwa kepada Allah niscaya Dia akan membukakan jalan keluar baginya, dan Dia memberinya rezeki dari arah yang tidak disangka-sangkanya.',
    mood: 'rezeki',
  },
  {
    id: 'hud-6',
    surah: 'Hud',
    ayahNumber: '6',
    arabic: 'وَمَا مِن دَابَّةٍ فِي الْأَرْضِ إِلَّا عَلَى اللَّهِ رِزْقُهَا',
    latin: 'Wa maa min daabbatin fil-ardi illaa \'alallaahi rizquhaa.',
    translation: 'Dan tidak satu pun makhluk bergerak di bumi melainkan dijamin Allah rezekinya.',
    mood: 'rezeki',
  },
  {
    id: 'al-insyirah-5-6',
    surah: 'Al-Insyirah',
    ayahNumber: '5-6',
    arabic: 'فَإِنَّ مَعَ الْعُسْرِ يُسْرًا ۝ إِنَّ مَعَ الْعُسْرِ يُسْرًا',
    latin: 'Fa inna ma\'al-\'usri yusraa. Inna ma\'al-\'usri yusraa.',
    translation: 'Maka sesungguhnya beserta kesulitan ada kemudahan. Sesungguhnya beserta kesulitan itu ada kemudahan.',
    mood: 'semangat',
  },
  {
    id: 'ad-duha-3-4',
    surah: 'Ad-Duha',
    ayahNumber: '3-4',
    arabic: 'مَا وَدَّعَكَ رَبُّكَ وَمَا قَلَىٰ ۝ وَلَلْآخِرَةُ خَيْرٌ لَّكَ مِنَ الْأُولَىٰ',
    latin: 'Maa wadda\'aka rabbuka wa maa qalaa. Wa lal-aakhiratu khairul laka minal-uulaa.',
    translation: 'Tuhanmu tidak meninggalkan engkau dan tidak pula membencimu, dan sungguh yang kemudian itu lebih baik bagimu daripada yang permulaan.',
    mood: 'semangat',
  },
  {
    id: 'ali-imran-139',
    surah: 'Ali \'Imran',
    ayahNumber: '139',
    arabic: 'وَلَا تَهِنُوا وَلَا تَحْزَنُوا وَأَنتُمُ الْأَعْلَوْنَ إِن كُنتُم مُّؤْمِنِينَ',
    latin: 'Wa laa tahinuu wa laa tahzanuu wa antumul-a\'launa in kuntum mu\'miniin.',
    translation: 'Dan janganlah kamu merasa lemah, dan jangan pula bersedih hati, sebab kamu paling tinggi derajatnya jika kamu orang yang beriman.',
    mood: 'semangat',
  },
  {
    id: 'az-zumar-53',
    surah: 'Az-Zumar',
    ayahNumber: '53',
    arabic: 'لَا تَقْنَطُوا مِن رَّحْمَةِ اللَّهِ ۚ إِنَّ اللَّهَ يَغْفِرُ الذُّنُوبَ جَمِيعًا',
    latin: 'Laa taqnatuu mir rahmatillaah, innallaaha yaghfirudz-dzunuuba jamii\'aa.',
    translation: 'Janganlah kamu berputus asa dari rahmat Allah. Sesungguhnya Allah mengampuni dosa-dosa semuanya.',
    mood: 'taubat',
  },
  {
    id: 'al-baqarah-186',
    surah: 'Al-Baqarah',
    ayahNumber: '186',
    arabic: 'وَإِذَا سَأَلَكَ عِبَادِي عَنِّي فَإِنِّي قَرِيبٌ ۖ أُجِيبُ دَعْوَةَ الدَّاعِ إِذَا دَعَانِ',
    latin: 'Wa idzaa sa\'alaka \'ibaadii \'annii fa innii qariib, ujiibu da\'watad-daa\'i idzaa da\'aan.',
    translation: 'Dan apabila hamba-hamba-Ku bertanya kepadamu tentang Aku, maka sesungguhnya Aku dekat. Aku kabulkan permohonan orang yang berdoa apabila dia berdoa kepada-Ku.',
    mood: 'taubat',
  },
];

export const DAILY_DOA = [
  {
    id: 'doa-keteguhan-hati',
    category: 'Ketenangan',
    title: 'Doa Keteguhan Hati',
    arabic: 'يَا مُقَلِّبَ الْقُلُوبِ ثَبِّتْ قَلْبِي عَلَى دِينِكَ',
    latin: 'Yaa muqallibal quluub, tsabbit qalbii \'alaa diinik.',
    translation: 'Wahai Dzat yang membolak-balikkan hati, teguhkanlah hatiku di atas agama-Mu.',
  },
  {
    id: 'doa-sapu-jagat',
    category: 'Doa Al-Qur\'an',
    title: 'Doa Kebaikan Dunia & Akhirat',
    arabic: 'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ',
    latin: 'Rabbanaa aatinaa fid-dunyaa hasanatan wa fil-aakhirati hasanatan wa qinaa \'adzaaban-naar.',
    translation: 'Ya Tuhan kami, berilah kami kebaikan di dunia dan kebaikan di akhirat, dan lindungilah kami dari azab neraka.',
  },
  {
    id: 'doa-pagi-matsurat',
    category: 'Al-Ma\'tsurat',
    title: 'Dzikir Pagi — Syukur & Tawakal',
    arabic: 'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ وَالْحَمْدُ لِلَّهِ لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ',
    latin: 'Asbahnaa wa asbahal mulku lillaahi walhamdulillaahi laa ilaaha illallaahu wahdahuu laa syariika lah.',
    translation: 'Kami memasuki pagi dan kerajaan tetap milik Allah, segala puji bagi Allah, tiada tuhan selain Allah Yang Maha Esa.',
  },
  {
    id: 'doa-kemudahan',
    category: 'Aktivitas Harian',
    title: 'Doa Dimudahkan Segala Urusan',
    arabic: 'اللَّهُمَّ لَا سَهْلَ إِلَّا مَا جَعَلْتَهُ سَهْلًا وَأَنْتَ تَجْعَلُ الْحَزْنَ إِذَا شِئْتَ سَهْلًا',
    latin: 'Allaahumma laa sahla illaa maa ja\'altahuu sahlaa, wa anta taj\'alul hazna idzaa syi\'ta sahlaa.',
    translation: 'Ya Allah, tidak ada kemudahan kecuali yang Engkau buat mudah, dan Engkau menjadikan kesedihan/kesulitan jika Engkau kehendaki pasti akan menjadi mudah.',
  },
  {
    id: 'doa-orang-tua',
    category: 'Keluarga',
    title: 'Doa untuk Kedua Orang Tua',
    arabic: 'رَبِّ اغْفِرْ لِي وَلِوَالِدَيَّ وَارْحَمْهُمَا كَمَا رَبَّيَانِي صَغِيرًا',
    latin: 'Rabbighfir lii wa liwaalidayya warhamhumaa kamaa rabbayaanii shaghiiraa.',
    translation: 'Ya Tuhanku, ampunilah aku dan kedua orang tuaku, dan sayangilah keduanya sebagaimana mereka menyayangiku di waktu kecil.',
  },
  {
    id: 'doa-setelah-sholat',
    category: 'Seputar Sholat',
    title: 'Doa Mohon Pertolongan Ibadah',
    arabic: 'اللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ وَشُكْرِكَ وَحُسْنِ عِبَادَتِكَ',
    latin: 'Allaahumma a\'innii \'alaa dzikrika wa syukrika wa husni \'ibaadatik.',
    translation: 'Ya Allah, tolonglah aku agar selalu berdzikir kepada-Mu, bersyukur kepada-Mu, dan memperbagus ibadah kepada-Mu.',
  },
];

export const MAHFUDZOT_QUOTES = [
  {
    arabic: 'مَنْ جَدَّ وَجَدَ',
    latin: 'Man jadda wajada.',
    translation: 'Barangsiapa bersungguh-sungguh, maka ia akan berhasil.',
    author: 'Mahfudzot Klasik',
  },
  {
    arabic: 'مَنْ صَبَرَ ظَفِرَ',
    latin: 'Man shabara zhafira.',
    translation: 'Barangsiapa bersabar, maka ia akan beruntung.',
    author: 'Mahfudzot Klasik',
  },
  {
    arabic: 'لَنْ تَرْجِعَ الْأَيَّامُ الَّتِي مَضَتْ',
    latin: 'Lan tarji\'al ayyaamul latii madhat.',
    translation: 'Tidak akan pernah kembali hari-hari yang telah berlalu — maka jaga waktumu untuk sholat.',
    author: 'Hikmah Ulama',
  },
  {
    arabic: 'خَيْرُ النَّاسِ أَنْفَعُهُمْ لِلنَّاسِ',
    latin: 'Khairun-naasi anfa\'uhum lin-naas.',
    translation: 'Sebaik-baik manusia adalah yang paling bermanfaat bagi manusia lainnya.',
    author: 'HR. Ahmad',
  },
];

export const ASMAUL_HUSNA = [
  { num: 1, arabic: 'الرَّحْمَنُ', latin: 'Ar-Rahman', meaning: 'Yang Maha Pengasih' },
  { num: 2, arabic: 'الرَّحِيمُ', latin: 'Ar-Rahim', meaning: 'Yang Maha Penyayang' },
  { num: 3, arabic: 'الْمَلِكُ', latin: 'Al-Malik', meaning: 'Yang Maha Merajai' },
  { num: 4, arabic: 'الْقُدُّوسُ', latin: 'Al-Quddus', meaning: 'Yang Maha Suci' },
  { num: 5, arabic: 'السَّلَامُ', latin: 'As-Salam', meaning: 'Yang Maha Memberi Kesejahteraan' },
  { num: 6, arabic: 'الْمُؤْمِنُ', latin: 'Al-Mu\'min', meaning: 'Yang Maha Memberi Keamanan' },
  { num: 7, arabic: 'الْمُهَيْمِنُ', latin: 'Al-Muhaymin', meaning: 'Yang Maha Pemelihara' },
  { num: 8, arabic: 'الْعَزِيزُ', latin: 'Al-Aziz', meaning: 'Yang Maha Perkasa' },
  { num: 9, arabic: 'الْجَبَّارُ', latin: 'Al-Jabbar', meaning: 'Yang Memiliki Mutlak Kegagahan' },
  { num: 10, arabic: 'الْخَالِقُ', latin: 'Al-Khaliq', meaning: 'Yang Maha Pencipta' },
  { num: 11, arabic: 'الْغَفَّارُ', latin: 'Al-Ghaffar', meaning: 'Yang Maha Pengampun' },
  { num: 12, arabic: 'الرَّزَّاقُ', latin: 'Ar-Razzaq', meaning: 'Yang Maha Pemberi Rezeki' },
  { num: 13, arabic: 'الْفَتَّاحُ', latin: 'Al-Fattah', meaning: 'Yang Maha Pembuka Rahmat' },
  { num: 14, arabic: 'الْعَلِيمُ', latin: 'Al-Alim', meaning: 'Yang Maha Mengetahui' },
  { num: 15, arabic: 'السَّمِيعُ', latin: 'As-Sami\'', meaning: 'Yang Maha Mendengar' },
  { num: 16, arabic: 'الْبَصِيرُ', latin: 'Al-Bashir', meaning: 'Yang Maha Melihat' },
  { num: 17, arabic: 'اللَّطِيفُ', latin: 'Al-Latif', meaning: 'Yang Maha Lembut' },
  { num: 18, arabic: 'الْوَدُودُ', latin: 'Al-Wadud', meaning: 'Yang Maha Mengasihi' },
  { num: 19, arabic: 'الْوَكِيلُ', latin: 'Al-Wakil', meaning: 'Yang Maha Memelihara' },
  { num: 20, arabic: 'الْقَرِيبُ', latin: 'Al-Qarib', meaning: 'Yang Maha Dekat' },
];

export const FEATURED_SURAHS = [
  {
    number: 1,
    name: 'Al-Fatihah',
    arabicName: 'الفاتحة',
    meaning: 'Pembukaan',
    ayahCount: 7,
    ayahs: [
      { n: 1, ar: 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ', id: 'Dengan nama Allah Yang Maha Pengasih, Maha Penyayang.' },
      { n: 2, ar: 'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ', id: 'Segala puji bagi Allah, Tuhan seluruh alam,' },
      { n: 3, ar: 'الرَّحْمَٰنِ الرَّحِيمِ', id: 'Yang Maha Pengasih, Maha Penyayang,' },
      { n: 4, ar: 'مَالِكِ يَوْمِ الدِّينِ', id: 'Pemilik hari pembalasan.' },
      { n: 5, ar: 'إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ', id: 'Hanya kepada Engkaulah kami menyembah dan hanya kepada Engkaulah kami mohon pertolongan.' },
      { n: 6, ar: 'اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ', id: 'Tunjukilah kami jalan yang lurus,' },
      { n: 7, ar: 'صِرَاطَ الَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ الْمَغْضُوبِ عَلَيْهِمْ وَلَا الضَّالِّينَ', id: '(yaitu) jalan orang-orang yang telah Engkau beri nikmat kepadanya; bukan (jalan) mereka yang dimurkai, dan bukan (pula jalan) mereka yang sesat.' },
    ],
  },
  {
    number: 94,
    name: 'Al-Insyirah',
    arabicName: 'الشرح',
    meaning: 'Kelapangan',
    ayahCount: 8,
    ayahs: [
      { n: 1, ar: 'أَلَمْ نَشْرَحْ لَكَ صَدْرَكَ', id: 'Bukankah Kami telah melapangkan dadamu (Muhammad)?' },
      { n: 2, ar: 'وَوَضَعْنَا عَنكَ وِزْرَكَ', id: 'dan Kami pun telah menurunkan bebanmu darimu,' },
      { n: 3, ar: 'الَّذِي أَنقَضَ ظَهْرَكَ', id: 'yang memberatkan punggungmu,' },
      { n: 4, ar: 'وَرَفَعْنَا لَكَ ذِكْرَكَ', id: 'dan Kami tinggikan sebutan (nama)mu bagimu.' },
      { n: 5, ar: 'فَإِنَّ مَعَ الْعُسْرِ يُسْرًا', id: 'Maka sesungguhnya beserta kesulitan ada kemudahan,' },
      { n: 6, ar: 'إِنَّ مَعَ الْعُسْرِ يُسْرًا', id: 'sesungguhnya beserta kesulitan itu ada kemudahan.' },
      { n: 7, ar: 'فَإِذَا فَرَغْتَ فَانصَبْ', id: 'Maka apabila engkau telah selesai (dari sesuatu urusan), tetaplah bekerja keras (untuk urusan yang lain),' },
      { n: 8, ar: 'وَإِلَىٰ رَبِّكَ فَارْغَب', id: 'dan hanya kepada Tuhanmulah engkau berharap.' },
    ],
  },
  {
    number: 112,
    name: 'Al-Ikhlas',
    arabicName: 'الإخلاص',
    meaning: 'Ikhlas',
    ayahCount: 4,
    ayahs: [
      { n: 1, ar: 'قُلْ هُوَ اللَّهُ أَحَدٌ', id: 'Katakanlah (Muhammad), "Dialah Allah, Yang Maha Esa.' },
      { n: 2, ar: 'اللَّهُ الصَّمَدُ', id: 'Allah tempat meminta segala sesuatu.' },
      { n: 3, ar: 'لَمْ يَلِدْ وَلَمْ يُولَدْ', id: '(Allah) tidak beranak dan tidak pula diperanakkan.' },
      { n: 4, ar: 'وَلَمْ يَكُن لَّهُ كُفُوًا أَحَدٌ', id: 'Dan tidak ada sesuatu yang setara dengan Dia."' },
    ],
  },
  {
    number: 113,
    name: 'Al-Falaq',
    arabicName: 'الفلق',
    meaning: 'Subuh',
    ayahCount: 5,
    ayahs: [
      { n: 1, ar: 'قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ', id: 'Katakanlah, "Aku berlindung kepada Tuhan yang menguasai subuh (fajar),' },
      { n: 2, ar: 'مِن شَرِّ مَا خَلَقَ', id: 'dari kejahatan (makhluk yang) Dia ciptakan,' },
      { n: 3, ar: 'وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ', id: 'dan dari kejahatan malam apabila telah gelap gulita,' },
      { n: 4, ar: 'وَمِن شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ', id: 'dan dari kejahatan (perempuan-perempuan) penyihir yang meniup pada buhul-buhul (talinya),' },
      { n: 5, ar: 'وَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ', id: 'dan dari kejahatan orang yang dengki apabila dia dengki."' },
    ],
  },
  {
    number: 114,
    name: 'An-Nas',
    arabicName: 'الناس',
    meaning: 'Manusia',
    ayahCount: 6,
    ayahs: [
      { n: 1, ar: 'قُلْ أَعُوذُ بِرَبِّ النَّاسِ', id: 'Katakanlah, "Aku berlindung kepada Tuhannya manusia,' },
      { n: 2, ar: 'مَلِكِ النَّاسِ', id: 'Raja manusia,' },
      { n: 3, ar: 'إِلَٰهِ النَّاسِ', id: 'sembahan manusia,' },
      { n: 4, ar: 'مِن شَرِّ الْوَسْوَاسِ الْخَنَّاسِ', id: 'dari kejahatan (bisikan) setan yang bersembunyi,' },
      { n: 5, ar: 'الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ', id: 'yang membisikkan (kejahatan) ke dalam dada manusia,' },
      { n: 6, ar: 'مِنَ الْجِنَّةِ وَالنَّاسِ', id: 'dari (golongan) jin dan manusia."' },
    ],
  },
];

export function calculateQiblaBearing(lat, lng) {
  const rad = Math.PI / 180;
  const phi1 = lat * rad;
  const phi2 = 21.422487 * rad;
  const deltaLambda = (39.826206 - lng) * rad;
  const y = Math.sin(deltaLambda) * Math.cos(phi2);
  const x =
    Math.cos(phi1) * Math.sin(phi2) -
    Math.sin(phi1) * Math.cos(phi2) * Math.cos(deltaLambda);
  const theta = Math.atan2(y, x) * (180 / Math.PI);
  return (theta + 360) % 360;
}

export function calculateDistanceToKabahKm(lat, lng) {
  const R = 6371;
  const rad = Math.PI / 180;
  const dLat = (21.422487 - lat) * rad;
  const dLng = (39.826206 - lng) * rad;
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(lat * rad) * Math.cos(21.422487 * rad) * Math.sin(dLng / 2) ** 2;
  return Math.round(R * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a)));
}

export function computeKemenagPrayerTimes(date, lat, lng, tzOffsetHours = 7) {
  const rad = Math.PI / 180;
  const deg = 180 / Math.PI;
  let y = date.getFullYear();
  let m = date.getMonth() + 1;
  const day = date.getDate();
  if (m <= 2) {
    y -= 1;
    m += 12;
  }
  const A = Math.floor(y / 100);
  const B = 2 - A + Math.floor(A / 4);
  const jd =
    Math.floor(365.25 * (y + 4716)) +
    Math.floor(30.6001 * (m + 1)) +
    day +
    B -
    1524.5;

  const d = jd - 2451545.0;
  const g = ((357.529 + 0.98560028 * d) % 360 + 360) % 360;
  const q = ((280.459 + 0.98564736 * d) % 360 + 360) % 360;
  const L = ((q + 1.915 * Math.sin(g * rad) + 0.02 * Math.sin(2 * g * rad)) % 360 + 360) % 360;
  const e = 23.439 - 0.00000036 * d;
  const RA = (Math.atan2(Math.cos(e * rad) * Math.sin(L * rad), Math.cos(L * rad)) * deg) / 15;
  const decl = Math.asin(Math.sin(e * rad) * Math.sin(L * rad)) * deg;
  const eqt = q / 15 - ((RA % 24) + 24) % 24;
  const normalizedEqt = eqt > 12 ? eqt - 24 : eqt < -12 ? eqt + 24 : eqt;

  const transit = 12 + tzOffsetHours - lng / 15 - normalizedEqt;
  function hourAngle(altDeg) {
    const cosH =
      (Math.sin(altDeg * rad) - Math.sin(lat * rad) * Math.sin(decl * rad)) /
      (Math.cos(lat * rad) * Math.cos(decl * rad));
    return (Math.acos(Math.max(-1, Math.min(1, cosH))) * deg) / 15;
  }

  const subuh = transit - hourAngle(-20) + 2 / 60;
  const imsak = subuh - 10 / 60;
  const terbit = transit - hourAngle(-0.8333);
  const dhuha = terbit + 25 / 60;
  const dzuhur = transit + 2 / 60;
  const asrAlt = Math.atan(1 / (1 + Math.tan(Math.abs(lat - decl) * rad))) * deg;
  const ashar = transit + hourAngle(asrAlt) + 2 / 60;
  const maghrib = transit + hourAngle(-0.8333) + 2 / 60;
  const isya = transit + hourAngle(-18) + 2 / 60;

  return {
    imsak: hoursToHHMM(imsak),
    subuh: hoursToHHMM(subuh),
    terbit: hoursToHHMM(terbit),
    dhuha: hoursToHHMM(dhuha),
    dzuhur: hoursToHHMM(dzuhur),
    ashar: hoursToHHMM(ashar),
    maghrib: hoursToHHMM(maghrib),
    isya: hoursToHHMM(isya),
    tahajud: '02:30',
  };
}

function hoursToHHMM(h) {
  const normalized = ((h % 24) + 24) % 24;
  let totalMinutes = Math.round(normalized * 60);
  if (totalMinutes >= 24 * 60) totalMinutes = 24 * 60 - 1;
  return `${String(Math.floor(totalMinutes / 60)).padStart(2, '0')}:${String(totalMinutes % 60).padStart(2, '0')}`;
}

export async function fetchPrayerTimes(date, city) {
  const dd = String(date.getDate()).padStart(2, '0');
  const mm = String(date.getMonth() + 1).padStart(2, '0');
  const yyyy = date.getFullYear();
  const offline = computeKemenagPrayerTimes(date, city.lat, city.lng, city.tz ?? 7);
  try {
    const res = await fetch(
      `https://api.aladhan.com/v1/timings/${dd}-${mm}-${yyyy}?latitude=${city.lat}&longitude=${city.lng}&method=20`,
    );
    if (!res.ok) throw new Error('Aladhan unavailable');
    const data = await res.json();
    const t = data?.data?.timings;
    if (!t) throw new Error('Missing timings');
    const clean = (val, fallback) => (val ? String(val).slice(0, 5) : fallback);
    const terbit = clean(t.Sunrise, offline.terbit);
    const dhuhaMins = hhmmToMinutes(terbit) + 25;
    const dhuha = `${String(Math.floor(dhuhaMins / 60) % 24).padStart(2, '0')}:${String(dhuhaMins % 60).padStart(2, '0')}`;
    return {
      source: 'Kemenag RI',
      hijri: data?.data?.date?.hijri
        ? `${data.data.date.hijri.day} ${data.data.date.hijri.month?.en || ''} ${data.data.date.hijri.year} H`
        : '',
      times: {
        imsak: clean(t.Imsak, offline.imsak),
        subuh: clean(t.Fajr, offline.subuh),
        terbit,
        dhuha,
        dzuhur: clean(t.Dhuhr, offline.dzuhur),
        ashar: clean(t.Asr, offline.ashar),
        maghrib: clean(t.Maghrib, offline.maghrib),
        isya: clean(t.Isha, offline.isya),
        tahajud: '02:30',
      },
    };
  } catch {
    return {
      source: 'Kalkulasi Kemenag RI (Offline)',
      hijri: '',
      times: offline,
    };
  }
}

export function getLocalDateKey(date = new Date()) {
  return `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`;
}

export function hhmmToMinutes(hhmm) {
  const [h, m] = String(hhmm).split(':').map(Number);
  return h * 60 + m;
}
