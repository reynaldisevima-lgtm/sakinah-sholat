# Sakinah — Pengingat Sholat, Layar Kunci Foto Sholat & Quote Ayat Al-Qur'an

Aplikasi pengingat sholat 5 waktu, **Layar Kunci Bukti Foto Sholat**, quote ayat Al-Qur'an harian & sesuai suasana hati, tracker istiqomah, kompas arah kiblat, dan tasbih digital berbasis **Flutter** (`com.sakinah.sakinah_sholat` / `com.sakinah.sakinahSholat`), siap di-build otomatis ke **Android (`.apk`)** dan **iOS (`.ipa`)** melalui **SHIPBRICK + GitHub Actions (`ubuntu-latest` & `macos-15`)**.

## Web Companion (Sinkronisasi Cloud)
- Akses langsung lewat browser: https://sakinah-sholat-764497569086.asia-southeast1.run.app
- Login Google 1-klik untuk menyinkronkan catatan sholat, galeri bukti foto sholat, ayat Al-Qur'an favorit, kota pilihan, dan hitungan tasbih antar perangkat.

## Fitur Utama
- **Jadwal Sholat Otomatis (Kemenag RI)**: Pilihan 20 kota di Indonesia dengan API Kemenag RI + kalkulasi astronomis offline fallback, live countdown menuju waktu sholat berikutnya, dan notifikasi lokal 5 waktu.
- **Layar Kunci Bukti Foto Sholat (Prayer Lock Screen)**: Saat waktu sholat tiba dan bukti foto sholat belum dilampirkan, layar aplikasi otomatis terkunci penuh (termasuk dukungan *Screen Pinning / Lock Task* di Android) hingga pengguna mengambil/melampirkan foto bukti sholat (sajadah, mukena, atau masjid). Dilengkapi opsi darurat *Tunda 5 Menit* dan *Udzur Syar'i*.
- **Quote Ayat Al-Qur'an**: Kurasi ayat Al-Qur'an lengkap teks Arab, latin, dan terjemahan bahasa Indonesia dengan filter suasana hati (*Sholat, Tenang, Sabar, Syukur, Rezeki, Semangat, Taubat*), simpan favorit ke cloud, dan tombol bagikan (plus unduh kartu quote PNG di Web Companion).
- **Tracker Istiqomah 5 Waktu**: Ringkasan progres harian, streak 5 waktu, grafik 7 hari terakhir, dan galeri bukti foto sholat.
- **Kompas Arah Kiblat & Tasbih Digital**: Perhitungan arah Ka'bah akurat berbasis sensor magnetometer + counter dzikir dengan preset Subhanallah, Alhamdulillah, Allahu Akbar, Astaghfirullah, dan Sholawat.

---

## Cara Install ke HP (Android `.apk` & iPhone `.ipa` via SHIPBRICK)

1. Setiap push ke branch `main` otomatis menjalankan workflow **`ShipBrick Release (Sakinah Android & iOS)`**.
2. Buka tab **Actions** di GitHub repo ini:
   - **Android**: unduh artifact **`Sakinah-Android-APK`** → install `.apk` di HP/Tablet Android.
   - **iPhone / iPad (Gratis Sideload)**: unduh artifact **`Sakinah-iOS-Sideload-IPA`** → install lewat **Sideloadly**, **AltStore**, atau **SideStore** (lalu di iPhone: *Settings → General → VPN & Device Management → Trust*).
3. **Publish ke TestFlight / App Store via SHIPBRICK**: hubungkan repo ini ke dashboard SHIPBRICK, isi GitHub Secrets sertifikat Apple (`.p12`, `.mobileprovision`, `.p8`), lalu jalankan workflow dengan `distribution_mode: testflight_or_appstore`.
