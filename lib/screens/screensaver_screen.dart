import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/quran_data.dart';
import '../models/sakinah_models.dart';
import '../services/native_bridge.dart';
import '../state/sakinah_state.dart';

/// Full-screen Screensaver / StandBy Clock mode for iPhone, iPad, Android Phones & Tablets.
/// Renders the user's exact selected Wallpaper theme, Quran quote, live clock, and prayer times,
/// while keeping the device screen awake (FLAG_KEEP_SCREEN_ON / isIdleTimerDisabled).
class SakinahScreensaverScreen extends StatefulWidget {
  const SakinahScreensaverScreen({super.key, required this.state});

  final SakinahState state;

  @override
  State<SakinahScreensaverScreen> createState() =>
      _SakinahScreensaverScreenState();
}

class _SakinahScreensaverScreenState extends State<SakinahScreensaverScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  Timer? _clockTimer;
  DateTime _now = DateTime.now();
  bool _showControls = true;
  bool _nightDim = false;

  @override
  void initState() {
    super.initState();
    NativeBridge.setKeepScreenOn(true);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat(reverse: true);
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted && _showControls) {
        setState(() => _showControls = false);
      }
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _anim.dispose();
    NativeBridge.setKeepScreenOn(false);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  String _formatClock(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    final s = dt.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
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
    return AnimatedBuilder(
      animation: Listenable.merge([widget.state, _anim]),
      builder: (context, _) {
        final s = widget.state;
        final theme = s.activeWallpaperTheme;
        final quote = s.activeWallpaperQuote;
        final next = s.nextPrayerInfo;
        final size = MediaQuery.of(context).size;
        final isLandscape = size.width > size.height;
        final t = _anim.value;
        // Subtle OLED burn-in drift
        final driftX = math.sin(t * math.pi * 2) * 5.0;
        final driftY = math.cos(t * math.pi * 2) * 5.0;

        return Scaffold(
          backgroundColor: Colors.black,
          body: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _showControls = !_showControls),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // 1. Selected Wallpaper Theme Backdrop (Live Makkah OR Gradient)
                if (theme.bgAssetPath != null)
                  Transform.scale(
                    scale: 1.03 + (t * 0.05),
                    child: Image.asset(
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
                  )
                else
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [theme.bgTop, theme.bgBottom],
                      ),
                    ),
                  ),

                // 2. Scrim overlay for crisp typography & optional Night Dim mode
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: theme.bgAssetPath != null
                          ? [
                              Color.fromRGBO(4, 15, 22, _nightDim ? 0.85 : 0.68),
                              Color.fromRGBO(4, 15, 22, _nightDim ? 0.72 : 0.34),
                              Color.fromRGBO(4, 15, 22, _nightDim ? 0.88 : 0.76),
                            ]
                          : [
                              Colors.black.withValues(alpha: _nightDim ? 0.62 : 0.08),
                              Colors.black.withValues(alpha: _nightDim ? 0.68 : 0.14),
                            ],
                    ),
                  ),
                ),

                // 3. Main Responsive Screensaver Content (Portrait & Landscape Tablet/StandBy)
                SafeArea(
                  child: Transform.translate(
                    offset: Offset(driftX, driftY),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: isLandscape ? 32 : 20,
                        vertical: isLandscape ? 16 : 22,
                      ),
                      child: isLandscape
                          ? _buildLandscapeLayout(s, theme, quote, next)
                          : _buildPortraitLayout(s, theme, quote, next),
                    ),
                  ),
                ),

                // 4. Tap-to-show floating controls (Night Dim + Exit)
                if (_showControls)
                  Positioned(
                    top: MediaQuery.of(context).padding.top + 10,
                    right: 14,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FilledButton.tonalIcon(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.black54,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => setState(() => _nightDim = !_nightDim),
                          icon: Icon(
                            _nightDim
                                ? Icons.brightness_high_rounded
                                : Icons.bedtime_rounded,
                            size: 16,
                          ),
                          label: Text(_nightDim ? 'Terang' : 'Redup'),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFD6A347),
                            foregroundColor: const Color(0xFF1F1606),
                          ),
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close_rounded, size: 16),
                          label: const Text('Keluar'),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPortraitLayout(
    SakinahState s,
    WallpaperThemePreset theme,
    QuranQuote quote,
    ({PrayerKey key, String time, Duration remaining, double progress}) next,
  ) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildClockHeader(s, theme, next, compact: false),
        Flexible(child: _buildQuoteCard(s, theme, quote)),
        if (s.wpShowSchedule) _buildScheduleBar(s, theme),
      ],
    );
  }

  Widget _buildLandscapeLayout(
    SakinahState s,
    WallpaperThemePreset theme,
    QuranQuote quote,
    ({PrayerKey key, String time, Duration remaining, double progress}) next,
  ) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                flex: 5,
                child: _buildClockHeader(s, theme, next, compact: true),
              ),
              const SizedBox(width: 24),
              Expanded(
                flex: 6,
                child: _buildQuoteCard(s, theme, quote),
              ),
            ],
          ),
        ),
        if (s.wpShowSchedule) ...[
          const SizedBox(height: 12),
          _buildScheduleBar(s, theme),
        ],
      ],
    );
  }

  Widget _buildClockHeader(
    SakinahState s,
    WallpaperThemePreset theme,
    ({PrayerKey key, String time, Duration remaining, double progress}) next, {
    required bool compact,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (s.wpShowDate) ...[
          Text(
            '${theme.bgAssetPath != null ? 'LIVE MAKKAH' : 'SAKINAH'} • ${s.city.name.toUpperCase()}',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: theme.accent,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.4,
            ),
          ),
          if (s.hijriDate.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              s.hijriDate,
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.subtext, fontSize: 12),
            ),
          ],
          const SizedBox(height: 8),
        ],
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            _formatClock(_now),
            style: TextStyle(
              color: theme.text,
              fontSize: compact ? 58 : 64,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: theme.cardBg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: theme.accent.withValues(alpha: 0.4)),
          ),
          child: Text(
            'Menuju ${next.key.label} (${next.time}) • ${_formatDuration(next.remaining)}',
            style: TextStyle(
              color: theme.accent,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuoteCard(
    SakinahState s,
    WallpaperThemePreset theme,
    QuranQuote quote,
  ) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: theme.accent.withValues(alpha: 0.32)),
      ),
      child: Center(
        child: SingleChildScrollView(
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
                    fontSize: 22,
                    height: 1.85,
                  ),
                ),
                const SizedBox(height: 10),
              ],
              Text(
                '"${quote.translation}"',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: theme.subtext,
                  fontSize: 14.5,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                quote.reference,
                style: TextStyle(
                  color: theme.accent,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScheduleBar(SakinahState s, WallpaperThemePreset theme) {
    final active = s.currentActivePrayer;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.accent.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: PrayerKey.values.map((k) {
          final isNow = active == k;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                k.label,
                style: TextStyle(
                  color: isNow ? theme.accent : theme.subtext,
                  fontSize: 11,
                  fontWeight: isNow ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                s.prayerTimes[k] ?? '--:--',
                style: TextStyle(
                  color: isNow ? theme.accent : theme.text,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}
