import 'package:flutter/material.dart';

import '../state/sakinah_state.dart';

class TrackerScreen extends StatelessWidget {
  const TrackerScreen({super.key, required this.state});

  final SakinahState state;

  @override
  Widget build(BuildContext context) {
    final dayNames = ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'];
    final photoLogs = state.allPrayerLogs
        .where((l) => l.hasPhoto)
        .toList()
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        const Text(
          'Tracker Istiqomah Sholat',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: Color(0xFF093528),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                value: '${state.todayCompletedCount}/5',
                label: 'Hari Ini',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                value: '${state.istiqomahStreakDays} hr',
                label: 'Streak 5 Waktu',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                value: '${state.totalPhotoProofs}',
                label: 'Bukti Foto',
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE2DCCB)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Grafik 7 Hari Terakhir',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF093528),
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 135,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(7, (idx) {
                    final dt = state.now.subtract(Duration(days: 6 - idx));
                    final count = state.completedCountForDate(dt).clamp(0, 5);
                    final barHeight = count == 0 ? 8.0 : (count / 5.0) * 86.0;
                    return Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            '$count',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0E4D3A),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            width: 24,
                            height: barHeight,
                            decoration: BoxDecoration(
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(8),
                                bottom: Radius.circular(4),
                              ),
                              gradient: const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0xFFC6933A), Color(0xFF0E4D3A)],
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            dayNames[dt.weekday % 7],
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF5A6B63),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE2DCCB)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Galeri Bukti Foto Sholat',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF093528),
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 12),
              if (photoLogs.isEmpty)
                const Text(
                  'Belum ada foto bukti sholat. Ambil foto sholat dari Jadwal atau saat Layar Kunci muncul.',
                  style: TextStyle(color: Color(0xFF5A6B63), fontSize: 13.5),
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: photoLogs.length > 12 ? 12 : photoLogs.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 0.85,
                  ),
                  itemBuilder: (context, index) {
                    final log = photoLogs[index];
                    final bytes = log.decodePhotoBytes();
                    return Column(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: bytes != null
                                ? Image.memory(
                                    bytes,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    gaplessPlayback: true,
                                  )
                                : Container(color: const Color(0xFFE5F1EC)),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${log.prayerKey.label} • ${log.date.substring(5)}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    );
                  },
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2DCCB)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0E4D3A),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 11.5, color: Color(0xFF5A6B63)),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
