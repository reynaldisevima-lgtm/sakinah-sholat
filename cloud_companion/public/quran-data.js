// Curated authentic Quranic verses (Indonesian translation), Indonesian cities,
// Kemenag RI astronomical prayer time calculator, and Qibla bearing math.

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
    id: 'ali-imran-200',
    surah: 'Ali \'Imran',
    ayahNumber: '200',
    arabic: 'يَا أَيُّهَا الَّذِينَ آمَنُوا اصْبِرُوا وَصَابِرُوا وَرَابِطُوا وَاتَّقُوا اللَّهَ لَعَلَّكُمْ تُفْلِحُونَ',
    latin: 'Yaa ayyuhalladziina aamanusbiruu wa saabiruu wa raabituu wattaqullaaha la\'allakum tuflihuun.',
    translation: 'Wahai orang-orang yang beriman! Bersabarlah kamu dan kuatkanlah kesabaranmu dan tetaplah bersiap siaga dan bertakwalah kepada Allah agar kamu beruntung.',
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
    id: 'ar-rahman-13',
    surah: 'Ar-Rahman',
    ayahNumber: '13',
    arabic: 'فَبِأَيِّ آلَاءِ رَبِّكُمَا تُكَذِّبَانِ',
    latin: 'Fabi\'ayyi aalaa\'i rabbikumaa tukadzdzibaan.',
    translation: 'Maka nikmat Tuhanmu yang manakah yang kamu dustakan?',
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
    id: 'al-baqarah-261',
    surah: 'Al-Baqarah',
    ayahNumber: '261',
    arabic: 'وَاللَّهُ يُضَاعِفُ لِمَن يَشَاءُ ۗ وَاللَّهُ وَاسِعٌ عَلِيمٌ',
    latin: 'Wallaahu yudaa\'ifu limay yasyaa\', wallaahu waasi\'un \'aliim.',
    translation: 'Allah melipatgandakan ganjaran bagi siapa yang Dia kehendaki. Dan Allah Maha Luas, Maha Mengetahui.',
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
    id: 'ar-rad-11',
    surah: 'Ar-Ra\'d',
    ayahNumber: '11',
    arabic: 'إِنَّ اللَّهَ لَا يُغَيِّرُ مَا بِقَوْمٍ حَتَّىٰ يُغَيِّرُوا مَا بِأَنفُسِهِمْ',
    latin: 'Innallaaha laa yughayyiru maa biqaumin hattaa yughayyiruu maa bi\'anfusihim.',
    translation: 'Sesungguhnya Allah tidak akan mengubah keadaan suatu kaum sebelum mereka mengubah keadaan diri mereka sendiri.',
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
  {
    id: 'al-anbiya-87',
    surah: 'Al-Anbiya',
    ayahNumber: '87',
    arabic: 'لَّا إِلَٰهَ إِلَّا أَنتَ سُبْحَانَكَ إِنِّي كُنتُ مِنَ الظَّالِمِينَ',
    latin: 'Laa ilaaha illaa anta subhaanaka innii kuntu minaz-zaalimiin.',
    translation: 'Tidak ada tuhan selain Engkau, Maha Suci Engkau. Sungguh, aku termasuk orang-orang yang zalim.',
    mood: 'taubat',
  },
];

// Great-circle bearing from (lat, lng) to Ka'bah (21.422487, 39.826206)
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

// Offline Kemenag RI prayer time approximation (Fajr 20°, Isha 18°, Shafi'i Asr, +2m ihtiyati)
export function computeKemenagPrayerTimes(date, lat, lng, tzOffsetHours = 7) {
  const rad = Math.PI / 180;
  const deg = 180 / Math.PI;

  const year = date.getFullYear();
  const month = date.getMonth() + 1;
  const day = date.getDate();

  // Julian date at 0h UTC
  let y = year;
  let m = month;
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
  const RA = Math.atan2(Math.cos(e * rad) * Math.sin(L * rad), Math.cos(L * rad)) * deg / 15;
  const decl = Math.asin(Math.sin(e * rad) * Math.sin(L * rad)) * deg;
  const eqt = q / 15 - ((RA % 24) + 24) % 24;
  const normalizedEqt = eqt > 12 ? eqt - 24 : eqt < -12 ? eqt + 24 : eqt;

  const transit = 12 + tzOffsetHours - lng / 15 - normalizedEqt;

  function hourAngle(altDeg) {
    const cosH =
      (Math.sin(altDeg * rad) - Math.sin(lat * rad) * Math.sin(decl * rad)) /
      (Math.cos(lat * rad) * Math.cos(decl * rad));
    const clamped = Math.max(-1, Math.min(1, cosH));
    return (Math.acos(clamped) * deg) / 15;
  }

  const subuh = transit - hourAngle(-20) + 2 / 60;
  const dzuhur = transit + 2 / 60;
  const asrAlt = Math.atan(1 / (1 + Math.tan(Math.abs(lat - decl) * rad))) * deg;
  const ashar = transit + hourAngle(asrAlt) + 2 / 60;
  const maghrib = transit + hourAngle(-0.8333) + 2 / 60;
  const isya = transit + hourAngle(-18) + 2 / 60;

  return {
    subuh: hoursToHHMM(subuh),
    dzuhur: hoursToHHMM(dzuhur),
    ashar: hoursToHHMM(ashar),
    maghrib: hoursToHHMM(maghrib),
    isya: hoursToHHMM(isya),
  };
}

function hoursToHHMM(h) {
  const normalized = ((h % 24) + 24) % 24;
  let totalMinutes = Math.round(normalized * 60);
  if (totalMinutes >= 24 * 60) totalMinutes = 24 * 60 - 1;
  const hh = Math.floor(totalMinutes / 60);
  const mm = totalMinutes % 60;
  return `${String(hh).padStart(2, '0')}:${String(mm).padStart(2, '0')}`;
}

export async function fetchPrayerTimes(date, city) {
  const dd = String(date.getDate()).padStart(2, '0');
  const mm = String(date.getMonth() + 1).padStart(2, '0');
  const yyyy = date.getFullYear();
  try {
    const res = await fetch(
      `https://api.aladhan.com/v1/timings/${dd}-${mm}-${yyyy}?latitude=${city.lat}&longitude=${city.lng}&method=20`,
    );
    if (!res.ok) throw new Error('Aladhan unavailable');
    const data = await res.json();
    const t = data?.data?.timings;
    if (!t) throw new Error('Missing timings');
    const clean = (val) => String(val).slice(0, 5);
    return {
      source: 'Kemenag RI',
      hijri: data?.data?.date?.hijri
        ? `${data.data.date.hijri.day} ${data.data.date.hijri.month?.en || ''} ${data.data.date.hijri.year} H`
        : '',
      times: {
        subuh: clean(t.Fajr),
        dzuhur: clean(t.Dhuhr),
        ashar: clean(t.Asr),
        maghrib: clean(t.Maghrib),
        isya: clean(t.Isha),
      },
    };
  } catch {
    return {
      source: 'Kalkulasi Kemenag RI (Offline)',
      hijri: '',
      times: computeKemenagPrayerTimes(date, city.lat, city.lng, city.tz ?? 7),
    };
  }
}

export function getLocalDateKey(date = new Date()) {
  const y = date.getFullYear();
  const m = String(date.getMonth() + 1).padStart(2, '0');
  const d = String(date.getDate()).padStart(2, '0');
  return `${y}-${m}-${d}`;
}

export function hhmmToMinutes(hhmm) {
  const [h, m] = String(hhmm).split(':').map(Number);
  return h * 60 + m;
}
