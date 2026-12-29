import 'package:flutter/material.dart';

import '../data/quran_data.dart';
import '../models/sakinah_models.dart';
import '../services/native_bridge.dart';
import '../state/sakinah_state.dart';
import 'live_makkah_screen.dart';
import 'screensaver_screen.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key, required this.state});

  final SakinahState state;

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  String _inspTab = 'ayat';
  int _inspIdx = 0;

  String _formatDuration(Duration d) {
    final total = d.inSeconds < 0 ? 0 : d.inSeconds;
    final h = (total ~/ 3600).toString().padLeft(2, '0');
    final m = ((total % 3600) ~/ 60).toString().padLeft(2, '0');
    final s = (total % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  Future<void> _attachPrayerPhoto(BuildContext context, PrayerKey key) async {
    final source = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded),
              title: Text('Ambil Foto Sholat ${key.label} (Kamera)'),
              onTap: () => Navigator.pop(ctx, 'camera'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('Pilih Foto dari Galeri'),
              onTap: () => Navigator.pop(ctx, 'gallery'),
            ),
            ListTile(
              leading: const Icon(Icons.spa_outlined),
              title: const Text("Catat Udzur Syar'i"),
              onTap: () => Navigator.pop(ctx, 'udzur'),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    if (source == 'udzur') {
      await widget.state.recordPrayerUdzur(key);
      return;
    }
    final s = widget.state;
    final dataUrl = await NativeBridge.capturePrayerPhoto(
      source: source,
      prayerName: key.label,
      cityName: s.city.name,
      latitude: s.city.latitude,
      longitude: s.city.longitude,
      hijriDate: s.hijriDate,
    );
    if (dataUrl != null && dataUrl.startsWith('data:image/')) {
      await widget.state
          .recordPrayerCompleted(prayerKey: key, photoDataUrl: dataUrl);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text('Alhamdulillah! Bukti foto Sholat ${key.label} tersimpan.'),
          ),
        );
      }
    } else if (dataUrl == 'error:camera_permission_denied' && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Izin kamera ditolak. Aktifkan izin Kamera di Pengaturan aplikasi.',
          ),
          action: SnackBarAction(
            label: 'Pengaturan',
            onPressed: () => NativeBridge.openAppSettings(),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final next = state.nextPrayerInfo;
    final currentActive = state.currentActivePrayer;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF15212F) : Colors.white;
    final borderCol = isDark ? const Color(0xFF25364A) : const Color(0xFFE2DCCB);

    final dailyAyat = quranQuotes[(state.now.day + _inspIdx) % quranQuotes.length];
    final dailyDoa = dailyDoaList[_inspIdx % dailyDoaList.length];
    final dailyKata = mahfudzotList[_inspIdx % mahfudzotList.length];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0A3A2B), Color(0xFF114232), Color(0xFF1B7457)],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0E4D3A).withValues(alpha: 0.28),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${state.autoLocationEnabled ? '📍 ' : ''}${state.city.name} • ${state.hijriDate.isNotEmpty ? state.hijriDate : state.prayerSource}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFFBEF264),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    tooltip: 'Deteksi Lokasi Saya (GPS)',
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    onPressed: state.isDetectingLocation
                        ? null
                        : () async {
                            final msg = await state.detectCurrentLocation();
                            if (context.mounted && msg != null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(msg)),
                              );
                            }
                          },
                    icon: state.isDetectingLocation
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFFBEF264),
                            ),
                          )
                        : const Icon(
                            Icons.my_location_rounded,
                            size: 18,
                            color: Color(0xFFBEF264),
                          ),
                  ),
                  Builder(
                    builder: (_) {
                      final dropdownCities = [
                        if (!indonesianCities.any((c) => c.name == state.city.name))
                          state.city,
                        ...indonesianCities,
                      ];
                      return DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: state.city.name,
                          dropdownColor: const Color(0xFF0E4D3A),
                          iconEnabledColor: const Color(0xFFBEF264),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                          items: dropdownCities
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c.name,
                                  child: Text(c.name),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val == null) return;
                            state.selectCity(
                              dropdownCities.firstWhere((c) => c.name == val),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Menuju Sholat ${next.key.label} (${next.time})',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _formatDuration(next.remaining),
                style: const TextStyle(
                  color: Color(0xFFFBE3AE),
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: next.progress,
                  minHeight: 6,
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  valueColor: const AlwaysStoppedAnimation(Color(0xFFBEF264)),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  Text('Imsak ${state.imsakTime}', style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
                  Text('Terbit ${state.terbitTime}', style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
                  Text('Dhuha ${state.dhuhaTime}', style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
                  Text('Tahajud ${state.tahajudTime}', style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.lock_rounded, color: Color(0xFFF6DCA3), size: 18),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Kunci Layar Sebelum Foto Sholat',
                        style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                    Switch(
                      value: state.lockScreenEnabled,
                      activeThumbColor: const Color(0xFFBEF264),
                      onChanged: state.setLockScreenEnabled,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFD6A347),
                      foregroundColor: const Color(0xFF1F1606),
                    ),
                    onPressed: state.triggerPreviewLock,
                    icon: const Icon(Icons.lock_outline_rounded, size: 18),
                    label: const Text('Uji Layar Kunci', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFBEF264),
                      foregroundColor: const Color(0xFF0E1F0A),
                    ),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => LiveMakkahScreen(state: state),
                        ),
                      );
                    },
                    icon: const Icon(Icons.mosque_rounded, size: 18),
                    label: const Text('Live Makkah', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFF6DCA3),
                      side: BorderSide(color: const Color(0xFFF6DCA3).withValues(alpha: 0.55)),
                    ),
                    onPressed: () {
                      state.syncNativeWallpaperAndScreensaver();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => SakinahScreensaverScreen(state: state),
                        ),
                      );
                    },
                    icon: const Icon(Icons.nights_stay_rounded, size: 17),
                    label: const Text('Screensaver'),
                  ),
                  if (Theme.of(context).platform == TargetPlatform.android &&
                      state.lockScreenEnabled)
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(color: Colors.white.withValues(alpha: 0.35)),
                      ),
                      onPressed: () async {
                        await state.requestStrictLockOverlayIfNeeded();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Aktifkan "Tampil di Atas Aplikasi Lain" untuk Sakinah agar layar kunci sholat tidak bisa ditutup.',
                              ),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.shield_rounded, size: 17),
                      label: const Text('Izin Anti-Tutup'),
                    ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(color: Colors.white.withValues(alpha: 0.35)),
                    ),
                    onPressed: () async {
                      final ok = await state.scheduleLocalNotifications();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              ok
                                  ? 'Alarm 5 waktu + pra-adzan ${state.reminderMinutesBefore} mnt aktif!'
                                  : 'Jadwal diperbarui (alarm lokal aktif di HP Android/iOS).',
                            ),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.alarm_on_rounded, size: 18),
                    label: const Text('Aktifkan Alarm'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        const Text(
          'Jadwal Sholat Hari Ini',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        ...PrayerKey.values.map((key) {
          final log = state.logForToday(key);
          final isDone = log != null && log.isDone;
          final isActive = currentActive == key;
          final photoBytes = log?.decodePhotoBytes();

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: isDone
                  ? (isDark ? const Color(0xFF14382B) : const Color(0xFFE5F1EC))
                  : isActive
                      ? (isDark ? const Color(0xFF2B2415) : const Color(0xFFF9F1DF))
                      : cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDone
                    ? const Color(0xFF3DA37F)
                    : isActive
                        ? const Color(0xFFC6933A)
                        : borderCol,
              ),
            ),
            child: Row(
              children: [
                if (photoBytes != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.memory(
                      photoBytes,
                      width: 44,
                      height: 44,
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                    ),
                  )
                else
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0E4D3A).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      isDone ? Icons.check_circle_rounded : Icons.mosque_rounded,
                      color: isDark ? const Color(0xFFBEF264) : const Color(0xFF0E4D3A),
                    ),
                  ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(key.label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                          const SizedBox(width: 6),
                          Text(key.arabic, style: const TextStyle(color: Colors.grey, fontSize: 15)),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        log?.status == 'completed'
                            ? 'Tercatat dengan bukti foto'
                            : log?.status == 'udzur'
                                ? "Dicatat udzur syar'i"
                                : isActive
                                    ? 'Waktu aktif — perlu bukti foto'
                                    : 'Belum ditunaikan',
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                Text(
                  state.prayerTimes[key] ?? '--:--',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: isDone ? cardBg : const Color(0xFF114232),
                    foregroundColor: isDone
                        ? (isDark ? const Color(0xFFBEF264) : const Color(0xFF0E4D3A))
                        : Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    minimumSize: Size.zero,
                  ),
                  onPressed: () => _attachPrayerPhoto(context, key),
                  child: Text(isDone ? 'Ubah' : 'Foto', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          );
        }),

        const SizedBox(height: 12),
        // Qareeb-style Inspirasi Harian (Ayat / Doa / Kata)
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderCol),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'INSPIRASI HARIAN',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, letterSpacing: 1.1, color: Color(0xFFC6933A)),
                  ),
                  Wrap(
                    spacing: 6,
                    children: [
                      ChoiceChip(
                        label: const Text('Ayat', style: TextStyle(fontSize: 11)),
                        selected: _inspTab == 'ayat',
                        onSelected: (_) => setState(() => _inspTab = 'ayat'),
                      ),
                      ChoiceChip(
                        label: const Text('Doa', style: TextStyle(fontSize: 11)),
                        selected: _inspTab == 'doa',
                        onSelected: (_) => setState(() => _inspTab = 'doa'),
                      ),
                      ChoiceChip(
                        label: const Text('Kata', style: TextStyle(fontSize: 11)),
                        selected: _inspTab == 'kata',
                        onSelected: (_) => setState(() => _inspTab = 'kata'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                _inspTab == 'ayat'
                    ? dailyAyat.arabic
                    : _inspTab == 'doa'
                        ? dailyDoa.arabic
                        : dailyKata.arabic,
                textAlign: TextAlign.right,
                textDirection: TextDirection.rtl,
                style: const TextStyle(fontSize: 21, height: 1.9, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                _inspTab == 'ayat'
                    ? '"${dailyAyat.translation}"'
                    : _inspTab == 'doa'
                        ? '"${dailyDoa.translation}"'
                        : '"${dailyKata.translation}"',
                style: const TextStyle(fontSize: 13.5, height: 1.55),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _inspTab == 'ayat'
                        ? dailyAyat.reference
                        : _inspTab == 'doa'
                            ? dailyDoa.title
                            : dailyKata.author,
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFFC6933A)),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _inspIdx++),
                    child: const Text('Ganti'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
