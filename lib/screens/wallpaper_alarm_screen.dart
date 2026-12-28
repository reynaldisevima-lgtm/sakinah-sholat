import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../data/quran_data.dart';
import '../models/sakinah_models.dart';
import '../services/native_bridge.dart';
import '../state/sakinah_state.dart';
import 'live_makkah_screen.dart';
import 'screensaver_screen.dart';

class WallpaperAlarmScreen extends StatefulWidget {
  const WallpaperAlarmScreen({super.key, required this.state});

  final SakinahState state;

  @override
  State<WallpaperAlarmScreen> createState() => _WallpaperAlarmScreenState();
}

class _WallpaperAlarmScreenState extends State<WallpaperAlarmScreen> {
  final GlobalKey _wallpaperKey = GlobalKey();
  bool _applyingWallpaper = false;

  Future<void> _applyWallpaper(String target) async {
    setState(() => _applyingWallpaper = true);
    try {
      final boundary = _wallpaperKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final pngBytes = byteData.buffer.asUint8List();
      final result = await NativeBridge.setWallpaper(pngBytes, target: target);
      if (!mounted) return;
      if (result == 'error:photos_permission_denied') {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Izin Foto iPhone ditolak. Aktifkan izin Foto di Pengaturan agar wallpaper bisa disimpan.',
            ),
            action: SnackBarAction(
              label: 'Pengaturan',
              onPressed: () => NativeBridge.openAppSettings(),
            ),
          ),
        );
        return;
      }
      final msg = result == 'applied'
          ? 'Alhamdulillah! Wallpaper berhasil dipasang ke layar HP.'
          : result == 'saved_to_photos'
              ? 'Alhamdulillah! Wallpaper HD tersimpan di Foto iPhone. Buka Foto → Bagikan → Gunakan sebagai Wallpaper.'
              : result == 'shared_ios'
                  ? 'Pilih "Simpan Gambar" atau pasang dari menu Bagikan iPhone.'
                  : 'Pemasangan wallpaper native aktif saat dijalankan di HP Android / iPhone.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) setState(() => _applyingWallpaper = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final theme = s.activeWallpaperTheme;
    final quote = s.activeWallpaperQuote;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF15212F) : Colors.white;
    final borderColor = isDark ? const Color(0xFF25364A) : const Color(0xFFE2DCCB);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        const Text(
          'Studio Wallpaper Ayat & Jadwal Sholat',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),

        // 9:16 Wallpaper Preview inside Phone Frame
        Center(
          child: Container(
            width: 240,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF0B1218),
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.28),
                  blurRadius: 22,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: RepaintBoundary(
                key: _wallpaperKey,
                child: AspectRatio(
                  aspectRatio: 9 / 18.5,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (theme.bgAssetPath != null)
                        Image.asset(
                          theme.bgAssetPath!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [theme.bgTop, theme.bgBottom],
                              ),
                            ),
                          ),
                        ),
                      Container(
                        padding: const EdgeInsets.fromLTRB(14, 22, 14, 14),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: theme.bgAssetPath != null
                                ? [
                                    const Color(0xB8040F16),
                                    const Color(0x38040F16),
                                    const Color(0x14040F16),
                                    const Color(0xD6040F16),
                                  ]
                                : [theme.bgTop, theme.bgBottom],
                            stops: theme.bgAssetPath != null
                                ? const [0.0, 0.4, 0.68, 1.0]
                                : null,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (s.wpShowDate)
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    theme.bgAssetPath != null
                                        ? 'LIVE MAKKAH • ${s.city.name.toUpperCase()}'
                                        : '☪ SAKINAH • ${s.city.name.toUpperCase()}',
                                    style: TextStyle(
                                      color: theme.accent,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.0,
                                    ),
                                  ),
                                  if (s.hijriDate.isNotEmpty)
                                    Text(
                                      s.hijriDate,
                                      style: TextStyle(
                                        color: theme.subtext,
                                        fontSize: 8,
                                      ),
                                    ),
                                ],
                              )
                            else
                              const SizedBox(height: 10),
                            Flexible(
                              child: Container(
                                margin: const EdgeInsets.symmetric(vertical: 8),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: theme.cardBg,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: SizedBox(
                                    width: 180,
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (s.wpShowArabic) ...[
                                          Text(
                                            quote.arabic,
                                            textAlign: TextAlign.center,
                                            textDirection: TextDirection.rtl,
                                            style: TextStyle(
                                              color: theme.text,
                                              fontSize: 13,
                                              height: 1.65,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                        ],
                                        Text(
                                          '"${quote.translation}"',
                                          textAlign: TextAlign.center,
                                          maxLines: 5,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: theme.subtext,
                                            fontSize: 9,
                                            height: 1.4,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          quote.reference,
                                          style: TextStyle(
                                            color: theme.accent,
                                            fontSize: 9,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (s.wpShowSchedule)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.cardBg,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'JADWAL SHOLAT HARI INI',
                                      style: TextStyle(
                                        color: theme.accent,
                                        fontSize: 7.5,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.7,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceAround,
                                        children: PrayerKey.values.map((k) {
                                          return Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 4,
                                            ),
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  k.label,
                                                  style: TextStyle(
                                                    color: theme.subtext,
                                                    fontSize: 7,
                                                  ),
                                                ),
                                                Text(
                                                  s.prayerTimes[k] ?? '--:--',
                                                  style: TextStyle(
                                                    color: theme.text,
                                                    fontSize: 8.5,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                        }).toList(),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              const SizedBox(height: 8),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),

        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: wallpaperThemes.map((t) {
              final selected = s.wallpaperThemeId == t.id;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(t.name),
                  selected: selected,
                  onSelected: (_) => s.setWallpaperTheme(t.id),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 10),

        Material(
          color: cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: borderColor),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: s.wallpaperQuoteId,
                  decoration: InputDecoration(
                    labelText: "Pilih Ayat Al-Qur'an untuk Wallpaper",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: quranQuotes
                      .map(
                        (q) => DropdownMenuItem(
                          value: q.id,
                          child: Text('${q.reference} (${q.mood})'),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) s.setWallpaperQuote(val);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Tampilkan Teks Arab Ayat'),
                  value: s.wpShowArabic,
                  onChanged: (v) => s.updateWallpaperOptions(showArabic: v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Tampilkan Jadwal Sholat 5 Waktu'),
                  value: s.wpShowSchedule,
                  onChanged: (v) => s.updateWallpaperOptions(showSchedule: v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Tampilkan Kota & Tanggal Hijriyah'),
                  value: s.wpShowDate,
                  onChanged: (v) => s.updateWallpaperOptions(showDate: v),
                ),
                if (defaultTargetPlatform != TargetPlatform.iOS) ...[
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFD6A347),
                      foregroundColor: const Color(0xFF1F1606),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () async {
                      await s.syncNativeWallpaperAndScreensaver();
                      final schedLine = PrayerKey.values
                          .map((k) => '${k.label} ${s.prayerTimes[k] ?? '--:--'}')
                          .join(' • ');
                      final res = await NativeBridge.openLiveMakkahWallpaper(
                        city: s.city.name,
                        quoteTranslation: quote.translation,
                        quoteRef: quote.reference,
                        scheduleLine: schedLine,
                      );
                      if (!context.mounted) return;
                      final msg = res == 'opened'
                          ? 'Pilih "Set Wallpaper" pada layar pratinjau Live Makkah Android!'
                          : 'Live Wallpaper Makkah aktif saat dijalankan di HP Android.';
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(msg)),
                      );
                    },
                    icon: const Icon(Icons.auto_awesome_rounded),
                    label: const Text(
                      'Pasang Live Wallpaper Makkah (Bergerak)',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF114232),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () async {
                      await s.syncNativeWallpaperAndScreensaver();
                      final res = await NativeBridge.openAndroidScreensaverSettings();
                      if (!context.mounted) return;
                      final msg = res == 'opened'
                          ? 'Pilih "Sakinah Screensaver" di Pengaturan Penghemat Layar Android/Tablet! Tampilan otomatis mengikuti pilihan wallpaper di atas.'
                          : 'Pengaturan Screensaver sistem aktif di HP/Tablet Android.';
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(msg)),
                      );
                    },
                    icon: const Icon(Icons.tablet_android_rounded, size: 18),
                    label: const Text(
                      'Pasang sebagai Screensaver Android / Tablet',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                FilledButton.tonalIcon(
                  onPressed: () {
                    s.syncNativeWallpaperAndScreensaver();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => SakinahScreensaverScreen(state: s),
                      ),
                    );
                  },
                  icon: const Icon(Icons.nights_stay_rounded, size: 18),
                  label: Text(
                    defaultTargetPlatform == TargetPlatform.iOS
                        ? 'Mode Screensaver / StandBy iPhone & iPad (Anti Layar Mati)'
                        : 'Jalankan Mode Screensaver / Jam Meja Sekarang',
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton.tonalIcon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => LiveMakkahScreen(state: s),
                      ),
                    );
                  },
                  icon: const Icon(Icons.fullscreen_rounded, size: 18),
                  label: const Text('Buka Mode Layar Penuh Live Makkah (Dalam App)'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => NativeBridge.openExternalUrl(
                    'https://www.youtube.com/SaudiQuranTv/streams',
                  ),
                  icon: const Icon(Icons.live_tv_rounded, size: 18),
                  label: const Text('Tonton Siaran Live Makkah 24/7 (Saudi Quran TV)'),
                ),
                const SizedBox(height: 10),
                if (defaultTargetPlatform == TargetPlatform.iOS) ...[
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFD6A347),
                      foregroundColor: const Color(0xFF1F1606),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: _applyingWallpaper
                        ? null
                        : () => _applyWallpaper('lock'),
                    icon: const Icon(Icons.photo_library_rounded, size: 18),
                    label: const Text(
                      'Simpan Wallpaper HD ke Foto iPhone',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _applyingWallpaper
                        ? null
                        : () => _applyWallpaper('share'),
                    icon: const Icon(Icons.ios_share_rounded, size: 18),
                    label: const Text('Bagikan / Pasang Wallpaper (Menu iOS)'),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF1D2C3F)
                          : const Color(0xFFF6F1E4),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Info iOS: Apple tidak menyediakan API Screensaver/Wallpaper otomatis pihak ketiga seperti Android. Gunakan "Mode Screensaver / StandBy" di atas (layar tetap menyala, mendukung posisi miring/tablet & mode redup malam sesuai tema/ayat pilihan), atau simpan Wallpaper HD lalu buka Foto → Bagikan → Gunakan sebagai Wallpaper.',
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.4,
                        color: isDark ? Colors.white70 : const Color(0xFF475569),
                      ),
                    ),
                  ),
                ] else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: _applyingWallpaper
                            ? null
                            : () => _applyWallpaper('lock'),
                        icon: const Icon(Icons.screen_lock_portrait_rounded, size: 18),
                        label: const Text('Pasang Lock Screen'),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: _applyingWallpaper
                            ? null
                            : () => _applyWallpaper('home'),
                        icon: const Icon(Icons.wallpaper_rounded, size: 18),
                        label: const Text('Pasang Home Screen'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _applyingWallpaper
                            ? null
                            : () => _applyWallpaper('both'),
                        icon: const Icon(Icons.smartphone_rounded, size: 18),
                        label: const Text('Pasang Keduanya'),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 22),
        const Text(
          'Alarm Pengingat Waktu Sholat',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        Material(
          color: cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: borderColor),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Aktifkan Alarm 5 Waktu Sholat',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text('Alarm otomatis saat masuk waktu & pra-adzan'),
                  value: s.alarmEnabled,
                  onChanged: s.setAlarmEnabled,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Pengingat Pra-Adzan',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [0, 5, 10, 15, 20, 30].map((mins) {
                    return ChoiceChip(
                      label: Text(mins == 0 ? 'Tepat Waktu' : '$mins mnt'),
                      selected: s.reminderMinutesBefore == mins,
                      onSelected: (_) => s.setReminderMinutesBefore(mins),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: s.selectedAdzanSound,
                        decoration: InputDecoration(
                          labelText: 'Suara Adzan / Alarm',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                        items: adzanSoundPresets
                            .map(
                              (p) => DropdownMenuItem(
                                value: p['id']!,
                                child: Text(p['label']!),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) s.setAdzanSound(v);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: () async {
                        final ok = await NativeBridge.playTestAlarmSound();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              ok
                                  ? 'Memutar nada alarm pengingat sholat...'
                                  : 'Uji suara alarm aktif saat dijalankan di HP Android/iOS.',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.volume_up_rounded, size: 18),
                      label: const Text('Uji'),
                    ),
                  ],
                ),
                const Divider(height: 24),
                ...PrayerKey.values.map(
                  (k) => SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Alarm ${k.label} (${s.prayerTimes[k] ?? '--:--'})'),
                    value: s.alarmEnabledMap[k] ?? true,
                    onChanged: (v) => s.togglePrayerAlarm(k, v),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
