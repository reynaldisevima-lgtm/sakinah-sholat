import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../data/quran_data.dart';
import '../services/native_bridge.dart';
import '../state/sakinah_state.dart';

class PrayerLockOverlay extends StatefulWidget {
  const PrayerLockOverlay({super.key, required this.state});

  final SakinahState state;

  @override
  State<PrayerLockOverlay> createState() => _PrayerLockOverlayState();
}

class _PrayerLockOverlayState extends State<PrayerLockOverlay> {
  String? _capturedPhotoDataUrl;
  Uint8List? _capturedPhotoBytes;
  bool _busy = false;
  String? _errorMsg;
  bool _showSettingsButton = false;

  @override
  void initState() {
    super.initState();
    NativeBridge.setLockTaskMode(true);
  }

  @override
  void dispose() {
    NativeBridge.setLockTaskMode(false);
    super.dispose();
  }

  Uint8List? _decodeDataUrlOnce(String dataUrl) {
    final idx = dataUrl.indexOf(',');
    if (idx < 0) return null;
    try {
      return base64Decode(dataUrl.substring(idx + 1));
    } catch (_) {
      return null;
    }
  }

  Future<void> _pickPhoto(String source) async {
    setState(() {
      _busy = true;
      _errorMsg = null;
      _showSettingsButton = false;
    });
    try {
      final s = widget.state;
      final dataUrl = await NativeBridge.capturePrayerPhoto(
        source: source,
        prayerName: s.lockTargetPrayer.label,
        cityName: s.city.name,
        latitude: s.city.latitude,
        longitude: s.city.longitude,
        hijriDate: s.hijriDate,
      );
      if (dataUrl != null && dataUrl.startsWith('data:image/')) {
        final bytes = _decodeDataUrlOnce(dataUrl);
        setState(() {
          _capturedPhotoDataUrl = dataUrl;
          _capturedPhotoBytes = bytes;
        });
      } else if (dataUrl == 'error:camera_permission_denied') {
        setState(() {
          _errorMsg =
              'Izin kamera ditolak. Ketuk "Buka Pengaturan Izin" untuk mengaktifkan Kamera, atau pilih foto dari Galeri.';
          _showSettingsButton = true;
        });
      } else if (dataUrl == 'error:camera_unavailable') {
        setState(() {
          _errorMsg =
              'Aplikasi kamera tidak tersedia di perangkat ini. Silakan gunakan tombol "Pilih Foto dari Galeri".';
        });
      } else if (dataUrl == 'error:gallery_unavailable') {
        setState(() {
          _errorMsg =
              'Galeri tidak dapat dibuka. Silakan coba lagi atau periksa izin aplikasi.';
          _showSettingsButton = true;
        });
      } else {
        setState(() {
          _errorMsg =
              'Pengambilan foto dibatalkan. Silakan ambil foto bukti sholat untuk membuka layar.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmUnlock() async {
    final photo = _capturedPhotoDataUrl;
    if (photo == null) return;
    setState(() => _busy = true);
    try {
      await widget.state.recordPrayerCompleted(
        prayerKey: widget.state.lockTargetPrayer,
        photoDataUrl: photo,
      );
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _capturedPhotoDataUrl = null;
          _capturedPhotoBytes = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final target = widget.state.lockTargetPrayer;
    final timeStr = widget.state.prayerTimes[target] ?? '--:--';
    final sholatQuotes = quranQuotes.where((q) => q.mood == 'sholat').toList();
    final quote = sholatQuotes[target.index % sholatQuotes.length];
    final previewBytes = _capturedPhotoBytes;

    return PopScope(
      canPop: false,
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF06251B), Color(0xFF0E4D3A), Color(0xFF123F31)],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(22),
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 460),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.09),
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                      color: const Color(0xFFF6DCA3).withValues(alpha: 0.4),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF6DCA3).withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: const Color(0xFFF6DCA3).withValues(alpha: 0.45),
                          ),
                        ),
                        child: const Icon(
                          Icons.lock_clock_rounded,
                          color: Color(0xFFF6DCA3),
                          size: 36,
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'LAYAR KUNCI PENGINGAT SHOLAT',
                        style: TextStyle(
                          color: Color(0xFFF6DCA3),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.3,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Waktunya Sholat ${target.label}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Waktu ${target.label} (${widget.state.city.name}) masuk pukul $timeStr. Lampirkan foto bukti sholat (sajadah, mukena, atau masjid) untuk membuka layar.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.86),
                          fontSize: 13.5,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.24),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          children: [
                            Text(
                              quote.arabic,
                              textAlign: TextAlign.center,
                              textDirection: TextDirection.rtl,
                              style: const TextStyle(
                                color: Color(0xFFFBE3AE),
                                fontSize: 19,
                                height: 1.8,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '"${quote.translation}" — ${quote.reference}',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.88),
                                fontSize: 12.5,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (previewBytes != null) ...[
                        const SizedBox(height: 16),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.memory(
                            previewBytes,
                            height: 210,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            gaplessPlayback: true,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          '✓ Stempel jam real-time, lokasi GPS & ID validasi tertanam otomatis pada foto',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFFBEF264),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      if (_errorMsg != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _errorMsg!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFFFFB4AB),
                            fontSize: 12.5,
                          ),
                        ),
                        if (_showSettingsButton) ...[
                          const SizedBox(height: 6),
                          TextButton.icon(
                            onPressed: () => NativeBridge.openAppSettings(),
                            icon: const Icon(
                              Icons.settings_rounded,
                              size: 16,
                              color: Color(0xFFF6DCA3),
                            ),
                            label: const Text(
                              'Buka Pengaturan Izin',
                              style: TextStyle(
                                color: Color(0xFFF6DCA3),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFD6A347),
                            foregroundColor: const Color(0xFF1F1606),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: _busy ? null : () => _pickPhoto('camera'),
                          icon: const Icon(Icons.camera_alt_rounded),
                          label: const Text(
                            'Ambil Foto Sholat (Kamera)',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.35),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: _busy ? null : () => _pickPhoto('gallery'),
                          icon: const Icon(Icons.photo_library_rounded),
                          label: const Text('Pilih Foto dari Galeri'),
                        ),
                      ),
                      if (_capturedPhotoDataUrl != null) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF28A776),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: _busy ? null : _confirmUnlock,
                            icon: const Icon(Icons.lock_open_rounded),
                            label: const Text(
                              'Simpan Bukti & Buka Layar',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          TextButton.icon(
                            onPressed: _busy
                                ? null
                                : widget.state.snoozeLockFor5Minutes,
                            icon: const Icon(
                              Icons.snooze_rounded,
                              size: 16,
                              color: Colors.white70,
                            ),
                            label: const Text(
                              'Tunda 5 Menit',
                              style: TextStyle(color: Colors.white70),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: _busy
                                ? null
                                : () => widget.state.recordPrayerUdzur(target),
                            icon: const Icon(
                              Icons.spa_outlined,
                              size: 16,
                              color: Colors.white70,
                            ),
                            label: const Text(
                              "Sedang Udzur Syar'i",
                              style: TextStyle(color: Colors.white70),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
