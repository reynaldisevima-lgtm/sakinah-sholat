import 'package:flutter/material.dart';

import '../data/quran_data.dart';
import '../models/sakinah_models.dart';
import '../services/native_bridge.dart';
import '../state/sakinah_state.dart';

class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key, required this.state});

  final SakinahState state;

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
      await state.recordPrayerUdzur(key);
      return;
    }
    final dataUrl = await NativeBridge.capturePrayerPhoto(source: source);
    if (dataUrl != null && dataUrl.startsWith('data:image/')) {
      await state.recordPrayerCompleted(prayerKey: key, photoDataUrl: dataUrl);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Alhamdulillah! Bukti foto Sholat ${key.label} tersimpan.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final next = state.nextPrayerInfo;
    final currentActive = state.currentActivePrayer;
    final daily = state.dailyQuote;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        // Hero Countdown Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0A3A2B), Color(0xFF145E46), Color(0xFF1B7457)],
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
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${state.city.name} • ${state.hijriDate.isNotEmpty ? state.hijriDate : state.prayerSource}',
                      style: const TextStyle(
                        color: Color(0xFFF6DCA3),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Spacer(),
                  DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: state.city.name,
                      dropdownColor: const Color(0xFF0E4D3A),
                      iconEnabledColor: const Color(0xFFF6DCA3),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                      items: indonesianCities
                          .map(
                            (c) => DropdownMenuItem(
                              value: c.name,
                              child: Text(c.name),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val == null) return;
                        final found = indonesianCities.firstWhere((c) => c.name == val);
                        state.selectCity(found);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Menuju Sholat ${next.key.label} (${next.time})',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _formatDuration(next.remaining),
                style: const TextStyle(
                  color: Color(0xFFFBE3AE),
                  fontSize: 36,
                  fontWeight: FontWeight.w800,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Switch(
                      value: state.lockScreenEnabled,
                      activeThumbColor: const Color(0xFFF6DCA3),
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
                    label: const Text(
                      'Uji Layar Kunci',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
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
                                  ? 'Pengingat notifikasi 5 waktu sholat aktif.'
                                  : 'Jadwal diperbarui (notifikasi lokal aktif di HP Android/iOS).',
                            ),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.notifications_active_outlined, size: 18),
                    label: const Text('Aktifkan Pengingat'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // 5-Time Prayer Schedule
        const Text(
          'Jadwal Sholat Hari Ini',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: Color(0xFF093528),
          ),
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
                  ? const Color(0xFFE5F1EC)
                  : isActive
                      ? const Color(0xFFF9F1DF)
                      : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDone
                    ? const Color(0xFFB3D9C9)
                    : isActive
                        ? const Color(0xFFC6933A)
                        : const Color(0xFFE2DCCB),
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
                    ),
                  )
                else
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0E4D3A).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      isDone ? Icons.check_circle_rounded : Icons.mosque_rounded,
                      color: const Color(0xFF0E4D3A),
                    ),
                  ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            key.label,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15.5,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            key.arabic,
                            style: const TextStyle(
                              color: Color(0xFF5A6B63),
                              fontSize: 15,
                            ),
                          ),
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
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF5A6B63),
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  state.prayerTimes[key] ?? '--:--',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: Color(0xFF093528),
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor:
                        isDone ? Colors.white : const Color(0xFF0E4D3A),
                    foregroundColor:
                        isDone ? const Color(0xFF0E4D3A) : Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    minimumSize: Size.zero,
                  ),
                  onPressed: () => _attachPrayerPhoto(context, key),
                  child: Text(
                    isDone ? 'Ubah' : 'Foto',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          );
        }),

        const SizedBox(height: 12),
        // Daily Quran Quote Spotlight
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              colors: [Color(0xFFFCFAF3), Color(0xFFF5EEDB)],
            ),
            border: Border.all(color: const Color(0xFFE6D7B1)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'AYAT PILIHAN HARI INI',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                  color: Color(0xFF8C6422),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                daily.arabic,
                textAlign: TextAlign.right,
                textDirection: TextDirection.rtl,
                style: const TextStyle(
                  fontSize: 22,
                  height: 1.9,
                  color: Color(0xFF093528),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '"${daily.translation}"',
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.55,
                  color: Color(0xFF17231E),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                daily.reference,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0E4D3A),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
