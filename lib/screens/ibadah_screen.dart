import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/quran_data.dart';
import '../state/sakinah_state.dart';

class IbadahScreen extends StatelessWidget {
  const IbadahScreen({super.key, required this.state});

  final SakinahState state;

  @override
  Widget build(BuildContext context) {
    final bearing = state.qiblaBearing;
    final relativeDeg = (bearing - state.compassHeading + 360) % 360;
    final dzikir = state.activeDzikir;
    final cyclePos = state.tasbihCount % dzikir.target;
    final round = (state.tasbihCount ~/ dzikir.target) + 1;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        // Qibla Compass Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE2DCCB)),
          ),
          child: Column(
            children: [
              const Text(
                'Kompas Arah Kiblat',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF093528),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${bearing.toStringAsFixed(1)}° dari Utara (${state.city.name})',
                style: const TextStyle(color: Color(0xFF5A6B63), fontSize: 13),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: 210,
                height: 210,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 210,
                      height: 210,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFFF6F3EA),
                        border: Border.all(
                          color: const Color(0xFF0E4D3A),
                          width: 6,
                        ),
                      ),
                    ),
                    const Positioned(
                      top: 10,
                      child: Text(
                        'U',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0E4D3A),
                        ),
                      ),
                    ),
                    Transform.rotate(
                      angle: relativeDeg * math.pi / 180.0,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.navigation_rounded,
                            color: Color(0xFFC6933A),
                            size: 42,
                          ),
                          Container(
                            width: 6,
                            height: 62,
                            decoration: BoxDecoration(
                              color: const Color(0xFF0E4D3A),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          const SizedBox(height: 52),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFFE2DCCB)),
                      ),
                      child: const Text(
                        'KIBLAT',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF093528),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Arahkan bagian atas HP ke panah emas untuk menghadap Ka\'bah.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF5A6B63), fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Digital Tasbih Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE2DCCB)),
          ),
          child: Column(
            children: [
              const Text(
                'Tasbih & Dzikir Digital',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF093528),
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: dzikir.id,
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                ),
                items: dzikirPresets
                    .map(
                      (p) => DropdownMenuItem(
                        value: p.id,
                        child: Text('${p.label} (${p.target}x)'),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) state.selectTasbihPreset(val);
                },
              ),
              const SizedBox(height: 14),
              Text(
                dzikir.arabic,
                textDirection: TextDirection.rtl,
                style: const TextStyle(
                  fontSize: 28,
                  color: Color(0xFF093528),
                  height: 1.7,
                ),
              ),
              Text(
                '${dzikir.label} — ${dzikir.meaning}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: Color(0xFF5A6B63)),
              ),
              const SizedBox(height: 18),
              GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  state.incrementTasbih();
                },
                child: Container(
                  width: 164,
                  height: 164,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const RadialGradient(
                      colors: [Color(0xFF1A7659), Color(0xFF093528)],
                    ),
                    border: Border.all(
                      color: const Color(0xFFE9D4A2),
                      width: 6,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0E4D3A).withValues(alpha: 0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${state.tasbihCount}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 44,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Target: $cyclePos / ${dzikir.target} (Putaran ke-$round)',
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF5A6B63),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: state.resetTasbih,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Reset Hitungan'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
