import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/quran_data.dart';
import '../state/sakinah_state.dart';

class IbadahScreen extends StatefulWidget {
  const IbadahScreen({super.key, required this.state});

  final SakinahState state;

  @override
  State<IbadahScreen> createState() => _IbadahScreenState();
}

class _IbadahScreenState extends State<IbadahScreen> {
  final TextEditingController _incomeCtrl = TextEditingController(text: '12000000');
  final TextEditingController _debtCtrl = TextEditingController(text: '0');

  @override
  void dispose() {
    _incomeCtrl.dispose();
    _debtCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final bearing = state.qiblaBearing;
    final distKm = state.distanceToKabahKm;
    final relativeDeg = (bearing - state.compassHeading + 360) % 360;
    final dzikir = state.activeDzikir;
    final cyclePos = state.tasbihCount % dzikir.target;
    final round = (state.tasbihCount ~/ dzikir.target) + 1;

    final income = double.tryParse(_incomeCtrl.text.trim()) ?? 0;
    final debt = double.tryParse(_debtCtrl.text.trim()) ?? 0;
    final net = math.max(0.0, income - debt);
    const nisabBulanan = 10625000.0;
    final wajibZakat = net >= nisabBulanan;
    final zakatAmount = wajibZakat ? (net * 0.025).round() : 0;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF15212F) : Colors.white;
    final borderCol = isDark ? const Color(0xFF25364A) : const Color(0xFFE2DCCB);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        // Qibla Compass with Distance to Ka'bah
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderCol),
          ),
          child: Column(
            children: [
              const Text('Kompas Arah Kiblat', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(
                "${bearing.toStringAsFixed(1)}° Barat Laut • $distKm km ke Ka'bah (${state.city.name})",
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey, fontSize: 12.5),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: 196,
                height: 196,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 196,
                      height: 196,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isDark ? const Color(0xFF1D2C3D) : const Color(0xFFF6F3EA),
                        border: Border.all(color: const Color(0xFF114232), width: 6),
                      ),
                    ),
                    const Positioned(
                      top: 8,
                      child: Text('U', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                    Transform.rotate(
                      angle: relativeDeg * math.pi / 180.0,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.navigation_rounded, color: Color(0xFFC6933A), size: 38),
                          Container(
                            width: 6,
                            height: 56,
                            decoration: BoxDecoration(
                              color: const Color(0xFF114232),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          const SizedBox(height: 48),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: borderCol),
                      ),
                      child: const Text('KIBLAT', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Digital Tasbih
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderCol),
          ),
          child: Column(
            children: [
              const Text('Tasbih & Dzikir Digital', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: dzikir.id,
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                ),
                items: dzikirPresets
                    .map((p) => DropdownMenuItem(value: p.id, child: Text('${p.label} (${p.target}x)')))
                    .toList(),
                onChanged: (val) {
                  if (val != null) state.selectTasbihPreset(val);
                },
              ),
              const SizedBox(height: 12),
              Text(dzikir.arabic, textDirection: TextDirection.rtl, style: const TextStyle(fontSize: 26, height: 1.7)),
              Text('${dzikir.label} — ${dzikir.meaning}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, color: Colors.grey)),
              const SizedBox(height: 14),
              GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  state.incrementTasbih();
                },
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const RadialGradient(colors: [Color(0xFF1A7659), Color(0xFF093528)]),
                    border: Border.all(color: const Color(0xFFBEF264), width: 6),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${state.tasbihCount}',
                    style: const TextStyle(color: Colors.white, fontSize: 42, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text('Target: $cyclePos / ${dzikir.target} (Putaran ke-$round)', style: const TextStyle(fontSize: 12.5, color: Colors.grey)),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: state.resetTasbih,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Reset Hitungan'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Target Ibadah Sunnah Harian (Qareeb-style)
        Material(
          color: cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: borderCol),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Target Ibadah Sunnah Harian', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                ...sunnahHabits.map(
                  (h) => CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(h.label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    subtitle: Text(h.desc, style: const TextStyle(fontSize: 12)),
                    value: state.sunnahDoneIds.contains(h.id),
                    onChanged: (_) => state.toggleSunnahHabit(h.id),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Doa Harian & Asmaul Husna
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderCol),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Doa Harian & Al-Ma'tsurat", style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              ...dailyDoaList.map(
                (d) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('${d.title} (${d.category})', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: Color(0xFFC6933A))),
                      const SizedBox(height: 4),
                      Text(d.arabic, textAlign: TextAlign.right, textDirection: TextDirection.rtl, style: const TextStyle(fontSize: 18, height: 1.8)),
                      Text(d.translation, style: const TextStyle(fontSize: 12.5, color: Colors.grey)),
                    ],
                  ),
                ),
              ),
              const Divider(height: 22),
              const Text('Asmaul Husna Pilihan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: asmaulHusnaList
                    .map(
                      (a) => Chip(
                        label: Text('${a.arabic}  ${a.latin} — ${a.meaning}', style: const TextStyle(fontSize: 11.5)),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Kalkulator Zakat Penghasilan (2.5%)
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderCol),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Kalkulator Zakat Penghasilan (2,5%)', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              TextField(
                controller: _incomeCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Penghasilan Bulanan (Rp)',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _debtCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Cicilan / Hutang Jatuh Tempo (Rp)',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF114232).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    Text(
                      'Rp $zakatAmount',
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      wajibZakat
                          ? 'Mencapai Nisab (Rp 10.625.000/bln) • Wajib Zakat 2,5%'
                          : 'Belum mencapai Nisab bulanan',
                      style: const TextStyle(fontSize: 12, color: Color(0xFFC6933A), fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
