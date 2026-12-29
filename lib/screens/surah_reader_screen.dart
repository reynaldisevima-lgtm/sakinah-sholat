import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/khatam_data.dart';
import '../services/native_bridge.dart';
import '../services/quran_reader_service.dart';
import '../state/sakinah_state.dart';

class SurahReaderScreen extends StatefulWidget {
  const SurahReaderScreen({
    super.key,
    required this.state,
    required this.surahNumber,
    this.initialAyah = 1,
    this.juzHint,
  });

  final SakinahState state;
  final int surahNumber;
  final int initialAyah;
  final int? juzHint;

  @override
  State<SurahReaderScreen> createState() => _SurahReaderScreenState();
}

class _SurahReaderScreenState extends State<SurahReaderScreen> {
  late int _currentSurah;
  late int _targetAyah;
  SurahDetail? _detail;
  bool _loading = true;
  String? _error;

  double _arabicFontSize = 26;
  bool _showLatin = true;
  bool _showTranslation = true;
  int _tilawahSeconds = 0;
  Timer? _tilawahTimer;

  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _currentSurah = widget.surahNumber.clamp(1, 114);
    _targetAyah = widget.initialAyah;
    _tilawahTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _tilawahSeconds++);
    });
    _loadSurah(_currentSurah, jumpToAyah: _targetAyah);
  }

  @override
  void dispose() {
    _tilawahTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  SurahMeta get _meta => allQuranSurahs.firstWhere(
        (s) => s.number == _currentSurah,
        orElse: () => allQuranSurahs.first,
      );

  Future<void> _loadSurah(int number, {int jumpToAyah = 1}) async {
    setState(() {
      _currentSurah = number.clamp(1, 114);
      _targetAyah = jumpToAyah;
      _loading = true;
      _error = null;
    });
    try {
      final data = await QuranReaderService.fetchSurah(_currentSurah);
      if (!mounted) return;
      setState(() {
        _detail = data;
        _loading = false;
      });
      if (jumpToAyah > 1) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scrollController.hasClients) {
            // Estimate offset smoothly to jump close to requested Juz start ayah
            final est = ((jumpToAyah - 1) * 190.0)
                .clamp(0.0, _scrollController.position.maxScrollExtent);
            _scrollController.jumpTo(est);
          }
        });
      } else if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  String _formatTimer(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _bookmarkAyah(SurahAyah ayah) async {
    final juz = widget.juzHint ?? _meta.juz;
    await widget.state.setLastRead(
      surah: _currentSurah,
      surahName: _meta.name,
      ayah: ayah.number,
      juz: juz,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Terakhir dibaca disimpan: QS. ${_meta.name} Ayat ${ayah.number} (Juz $juz)',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF15212F) : Colors.white;
    final borderCol = isDark ? const Color(0xFF25364A) : const Color(0xFFE2DCCB);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$_currentSurah. ${_meta.name}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            Text(
              '${_meta.meaning} • ${_meta.ayahCount} Ayat • Tilawah ${_formatTimer(_tilawahSeconds)}',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Perkecil Arab',
            onPressed: () =>
                setState(() => _arabicFontSize = (_arabicFontSize - 2).clamp(18, 38)),
            icon: const Icon(Icons.text_decrease_rounded, size: 20),
          ),
          IconButton(
            tooltip: 'Perbesar Arab',
            onPressed: () =>
                setState(() => _arabicFontSize = (_arabicFontSize + 2).clamp(18, 38)),
            icon: const Icon(Icons.text_increase_rounded, size: 20),
          ),
        ],
      ),
      body: Column(
        children: [
          // Quick Reading Controls Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: cardBg,
              border: Border(bottom: BorderSide(color: borderCol)),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FilterChip(
                    label: const Text('Latin'),
                    selected: _showLatin,
                    onSelected: (v) => setState(() => _showLatin = v),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('Terjemahan'),
                    selected: _showTranslation,
                    onSelected: (v) => setState(() => _showTranslation = v),
                  ),
                  const SizedBox(width: 8),
                  ActionChip(
                    avatar: const Icon(Icons.check_circle_outline_rounded, size: 16),
                    label: Text('Selesai 1 Sesi (Juz ${widget.state.currentKhatamJuz})'),
                    onPressed: () async {
                      final msg = await widget.state.markNextKhatamSlotDone();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(msg)),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 12),
                        Text("Memuat ayat Al-Qur'an..."),
                      ],
                    ),
                  )
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.wifi_off_rounded, size: 42),
                              const SizedBox(height: 10),
                              Text(_error!, textAlign: TextAlign.center),
                              const SizedBox(height: 14),
                              FilledButton.icon(
                                onPressed: () =>
                                    _loadSurah(_currentSurah, jumpToAyah: _targetAyah),
                                icon: const Icon(Icons.refresh_rounded),
                                label: const Text('Coba Muat Lagi'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : _buildAyahList(isDark, cardBg, borderCol),
          ),
        ],
      ),
    );
  }

  Widget _buildAyahList(bool isDark, Color cardBg, Color borderCol) {
    final detail = _detail!;
    final showBismillah = _currentSurah != 1 && _currentSurah != 9;

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      itemCount: detail.ayahs.length + 2,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF0A3A2B), Color(0xFF155E47)],
              ),
            ),
            child: Column(
              children: [
                Text(
                  detail.arabicName.isNotEmpty ? detail.arabicName : _meta.arabic,
                  style: const TextStyle(
                    color: Color(0xFFF6DCA3),
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_meta.name} (${_meta.meaning})',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${_meta.revelation} • ${_meta.ayahCount} Ayat • Juz ${widget.juzHint ?? _meta.juz}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                if (showBismillah) ...[
                  const Divider(height: 22, color: Colors.white24),
                  const Text(
                    'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      color: Color(0xFFFBE3AE),
                      fontSize: 23,
                      height: 1.7,
                    ),
                  ),
                ],
              ],
            ),
          );
        }

        if (index == detail.ayahs.length + 1) {
          return Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFD6A347),
                    foregroundColor: const Color(0xFF1F1606),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  onPressed: () async {
                    final msg = await widget.state.markNextKhatamSlotDone();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(msg)),
                      );
                    }
                  },
                  icon: const Icon(Icons.verified_rounded),
                  label: Text(
                    'Tandai Sesi Tilawah Juz ${widget.state.currentKhatamJuz} Selesai',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    if (_currentSurah > 1)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _loadSurah(_currentSurah - 1),
                          icon: const Icon(Icons.arrow_back_rounded, size: 18),
                          label: const Text('Surah Sebelumnya'),
                        ),
                      ),
                    if (_currentSurah > 1 && _currentSurah < 114)
                      const SizedBox(width: 8),
                    if (_currentSurah < 114)
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () => _loadSurah(_currentSurah + 1),
                          icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                          label: const Text('Surah Berikutnya'),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          );
        }

        final ayah = detail.ayahs[index - 1];
        final isLastRead = widget.state.lastReadSurah == _currentSurah &&
            widget.state.lastReadAyah == ayah.number;
        final isStartHighlight = _targetAyah > 1 && ayah.number == _targetAyah;

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isLastRead || isStartHighlight
                ? (isDark ? const Color(0xFF1A3429) : const Color(0xFFEAF5F0))
                : cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isLastRead || isStartHighlight
                  ? const Color(0xFFD6A347)
                  : borderCol,
              width: isLastRead || isStartHighlight ? 1.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0E4D3A).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$_currentSurah:${ayah.number}',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                        color: isDark
                            ? const Color(0xFFBEF264)
                            : const Color(0xFF0E4D3A),
                      ),
                    ),
                  ),
                  if (isLastRead) ...[
                    const SizedBox(width: 8),
                    const Text(
                      '🔖 Terakhir Dibaca',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFC6933A),
                      ),
                    ),
                  ],
                  const Spacer(),
                  IconButton(
                    tooltip: 'Tandai Terakhir Dibaca',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _bookmarkAyah(ayah),
                    icon: Icon(
                      isLastRead
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_add_outlined,
                      size: 19,
                      color: isLastRead ? const Color(0xFFD6A347) : null,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Bagikan Ayat',
                    visualDensity: VisualDensity.compact,
                    onPressed: () async {
                      final text =
                          '${ayah.arabic}\n\n"${ayah.translation}"\n— QS. ${_meta.name}: ${ayah.number} (Sakinah)';
                      final ok = await NativeBridge.shareText(text);
                      if (!ok) {
                        await Clipboard.setData(ClipboardData(text: text));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Ayat disalin ke clipboard.')),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.share_rounded, size: 18),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                ayah.arabic,
                textAlign: TextAlign.right,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontSize: _arabicFontSize,
                  height: 1.95,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (_showLatin && ayah.latin.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  ayah.latin,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontStyle: FontStyle.italic,
                    color: isDark
                        ? const Color(0xFFF6DCA3)
                        : const Color(0xFF0E4D3A),
                    height: 1.45,
                  ),
                ),
              ],
              if (_showTranslation && ayah.translation.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  ayah.translation,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.55,
                    color: isDark ? Colors.white.withValues(alpha: 0.88) : const Color(0xFF334155),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
