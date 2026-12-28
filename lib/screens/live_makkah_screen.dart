import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/quran_data.dart';
import '../services/native_bridge.dart';
import '../state/sakinah_state.dart';

/// Full-screen immersive Live Makkah 24/7 ambient screen inside Flutter (iOS & Android).
class LiveMakkahScreen extends StatefulWidget {
  const LiveMakkahScreen({super.key, required this.state});

  final SakinahState state;

  @override
  State<LiveMakkahScreen> createState() => _LiveMakkahScreenState();
}

class _LiveMakkahScreenState extends State<LiveMakkahScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ambientCtrl;
  Timer? _clockTimer;
  DateTime _utcNow = DateTime.now().toUtc();
  int _quoteIdx = 0;

  @override
  void initState() {
    super.initState();
    _quoteIdx = quranQuotes.indexWhere((q) => q.id == widget.state.wallpaperQuoteId);
    if (_quoteIdx < 0) _quoteIdx = 0;

    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat(reverse: true);

    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _utcNow = DateTime.now().toUtc());
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _ambientCtrl.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  String _formatMakkahTime() {
    final makkah = _utcNow.add(const Duration(hours: 3));
    final h = makkah.hour.toString().padLeft(2, '0');
    final m = makkah.minute.toString().padLeft(2, '0');
    final s = makkah.second.toString().padLeft(2, '0');
    return '$h:$m:$s AST';
  }

  String _formatDuration(Duration d) {
    final total = d.inSeconds < 0 ? 0 : d.inSeconds;
    final h = (total ~/ 3600).toString().padLeft(2, '0');
    final m = ((total % 3600) ~/ 60).toString().padLeft(2, '0');
    final s = (total % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final quote = quranQuotes[_quoteIdx % quranQuotes.length];

    return Scaffold(
      backgroundColor: const Color(0xFF040D13),
      body: AnimatedBuilder(
        animation: Listenable.merge([_ambientCtrl, widget.state]),
        builder: (context, _) {
          final next = widget.state.nextPrayerInfo;
          final scale = 1.0 + (_ambientCtrl.value * 0.08);

          return Stack(
            fit: StackFit.expand,
            children: [
              // Animated living Masjidil Haram & Ka'bah backdrop
              Transform.scale(
                scale: scale,
                child: Image.asset(
                  'assets/images/makkah_live.jpg',
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFF05131B), Color(0xFF0E3A2C)],
                      ),
                    ),
                  ),
                ),
              ),

              // Gently twinkling starry sky overlay
              CustomPaint(
                painter: _StarFieldPainter(phase: _ambientCtrl.value * 2 * math.pi),
              ),

              // Atmospheric top & bottom scrim keeping Ka'bah clear
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xCC040F16),
                      Color(0x30040F16),
                      Color(0x18040F16),
                      Color(0xDE040F16),
                    ],
                    stops: [0.0, 0.35, 0.62, 1.0],
                  ),
                ),
              ),

              // Foreground UI
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Top bar: LIVE MAKKAH badge, Makkah AST time, Close button
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xDCDC2626),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.circle, color: Colors.white, size: 8),
                                SizedBox(width: 6),
                                Text(
                                  'LIVE MAKKAH',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Makkah ${_formatMakkahTime()}',
                              style: const TextStyle(
                                color: Color(0xFFF7D88B),
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.of(context).pop(),
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.black.withValues(alpha: 0.45),
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(Icons.close_rounded),
                            tooltip: 'Tutup Mode Live Makkah',
                          ),
                        ],
                      ),

                      // Bottom glassmorphic verse + countdown + stream controls
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: const Color(0x9E041016),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: const Color(0xFFF7D88B).withValues(alpha: 0.35),
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Menuju Sholat ${next.key.label} (${widget.state.city.name}) • ${_formatDuration(next.remaining)}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Color(0xFFBEF264),
                                fontWeight: FontWeight.w800,
                                fontSize: 12.5,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              quote.arabic,
                              textAlign: TextAlign.center,
                              textDirection: TextDirection.rtl,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                height: 1.8,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '"${quote.translation}"',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.9),
                                fontSize: 13,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              quote.reference,
                              style: const TextStyle(
                                color: Color(0xFFF7D88B),
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              alignment: WrapAlignment.center,
                              children: [
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFFD6A347),
                                    foregroundColor: const Color(0xFF1F1606),
                                  ),
                                  onPressed: () => NativeBridge.openExternalUrl(
                                    'https://www.youtube.com/SaudiQuranTv/streams',
                                  ),
                                  icon: const Icon(Icons.live_tv_rounded, size: 17),
                                  label: const Text(
                                    'Video Live 24/7',
                                    style: TextStyle(fontWeight: FontWeight.w800),
                                  ),
                                ),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    side: BorderSide(
                                      color: Colors.white.withValues(alpha: 0.35),
                                    ),
                                  ),
                                  onPressed: () => NativeBridge.playTestAlarmSound(),
                                  icon: const Icon(Icons.volume_up_rounded, size: 17),
                                  label: const Text('Adzan'),
                                ),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    side: BorderSide(
                                      color: Colors.white.withValues(alpha: 0.35),
                                    ),
                                  ),
                                  onPressed: () => setState(() => _quoteIdx++),
                                  icon: const Icon(Icons.shuffle_rounded, size: 17),
                                  label: const Text('Ayat'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StarFieldPainter extends CustomPainter {
  const _StarFieldPainter({required this.phase});

  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < 22; i++) {
      final px = ((i * 197 + 43) % 100) / 100.0 * size.width;
      final py = ((i * 113 + 19) % 44) / 100.0 * size.height;
      final alpha = (0.25 + 0.55 * (0.5 + 0.5 * math.sin(phase + i * 0.7))).clamp(0.1, 0.9);
      paint.color = const Color(0xFFF7D88B).withValues(alpha: alpha);
      canvas.drawCircle(Offset(px, py), 1.3 + (i % 3) * 0.7, paint);
    }
  }

  @override
  bool shouldRepaint(_StarFieldPainter oldDelegate) => oldDelegate.phase != phase;
}
