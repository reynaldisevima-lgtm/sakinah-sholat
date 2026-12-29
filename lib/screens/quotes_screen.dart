import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/khatam_data.dart';
import '../data/quran_data.dart';
import '../models/sakinah_models.dart';
import '../services/native_bridge.dart';
import '../state/sakinah_state.dart';
import 'surah_reader_screen.dart';

class QuotesScreen extends StatefulWidget {
  const QuotesScreen({super.key, required this.state});

  final SakinahState state;

  @override
  State<QuotesScreen> createState() => _QuotesScreenState();
}

class _QuotesScreenState extends State<QuotesScreen> {
  String _section = 'khatam'; // khatam | surah | quote
  String _searchQuery = '';

  void _openSurah(int surahNumber, {int initialAyah = 1, int? juzHint}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SurahReaderScreen(
          state: widget.state,
          surahNumber: surahNumber,
          initialAyah: initialAyah,
          juzHint: juzHint,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF15212F) : Colors.white;
    final borderCol = isDark ? const Color(0xFF25364A) : const Color(0xFFE2DCCB);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        const Text(
          "Al-Qur'an & Khatam 30 Hari",
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        SegmentedButton<String>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: 'khatam', label: Text('Khatam 30 Hari')),
            ButtonSegment(value: 'surah', label: Text('114 Surah')),
            ButtonSegment(value: 'quote', label: Text('Quote Ayat')),
          ],
          selected: {_section},
          onSelectionChanged: (v) => setState(() => _section = v.first),
        ),
        const SizedBox(height: 14),
        if (_section == 'khatam')
          ..._buildKhatamView(context, state, isDark, cardBg, borderCol)
        else if (_section == 'surah')
          ..._buildSurahListView(context, isDark, cardBg, borderCol)
        else
          ..._buildQuoteView(context, state, isDark, cardBg, borderCol),
      ],
    );
  }

  List<Widget> _buildKhatamView(
    BuildContext context,
    SakinahState state,
    bool isDark,
    Color cardBg,
    Color borderCol,
  ) {
    final activeJuzNum = state.currentKhatamJuz;
    final activeJuz = khatamJuzList[activeJuzNum - 1];
    final pct = (state.khatamProgress * 100).round();
    final pagesRead = state.totalKhatamSlotsDone * 4;

    return [
      // Ramadhan 30-Day Khatam Hero Card
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0A3A2B), Color(0xFF155E47)],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    '🌙 TARGET 1 BULAN KHATAM RAMADHAN',
                    style: TextStyle(
                      color: Color(0xFFBEF264),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  '$pct%',
                  style: const TextStyle(
                    color: Color(0xFFFBE3AE),
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${state.completedJuzCount} / 30 Juz Selesai',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '±$pagesRead / 600 halaman • Rumus ringan: 4 halaman tiap selesai sholat fardhu (5x sehari = 1 Juz/hari).',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.86),
                fontSize: 12.5,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: state.khatamProgress,
                minHeight: 8,
                backgroundColor: Colors.white.withValues(alpha: 0.2),
                valueColor: const AlwaysStoppedAnimation(Color(0xFFBEF264)),
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFD6A347),
                    foregroundColor: const Color(0xFF1F1606),
                  ),
                  onPressed: () => _openSurah(
                    state.lastReadSurah,
                    initialAyah: state.lastReadAyah,
                    juzHint: state.lastReadJuz,
                  ),
                  icon: const Icon(Icons.menu_book_rounded, size: 18),
                  label: Text(
                    'Lanjut: ${state.lastReadSurahName} : ${state.lastReadAyah}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(color: Colors.white.withValues(alpha: 0.35)),
                  ),
                  onPressed: () => _openSurah(
                    activeJuz.startSurah,
                    initialAyah: activeJuz.startAyah,
                    juzHint: activeJuz.juz,
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 18),
                  label: Text('Baca Juz ${activeJuz.juz}'),
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),

      // Today's Target Juz (5 Prayer Sessions = 1 Juz)
      Material(
        color: cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: borderCol),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Target Hari Ini: Juz ${activeJuz.juz} (${activeJuz.title})',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          activeJuz.rangeLabel,
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? Colors.white70 : const Color(0xFF475569),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${state.juzSlotsDone(activeJuz.juz)}/5',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0E4D3A),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: PrayerKey.values.map((p) {
                  final done = state.isKhatamSlotDone(activeJuz.juz, p);
                  return FilterChip(
                    selected: done,
                    selectedColor: const Color(0xFF0E4D3A),
                    checkmarkColor: Colors.white,
                    labelStyle: TextStyle(
                      color: done
                          ? Colors.white
                          : (isDark ? Colors.white : const Color(0xFF17231E)),
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                    label: Text('${p.label} (4 hal)'),
                    onSelected: (_) => state.toggleKhatamSlot(activeJuz.juz, p),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 16),

      // 30-Juz Interactive Ramadhan Checklist
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Jadwal 30 Juz (Hari 1 – 30 Ramadhan)',
            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
          ),
          if (state.totalKhatamSlotsDone > 0)
            TextButton(
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Reset Progres Khatam?'),
                    content: const Text(
                      'Mulai ulang hitungan Khatam 30 Juz dari Juz 1 (cocok saat memasuki putaran khatam baru).',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Batal'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Reset'),
                      ),
                    ],
                  ),
                );
                if (ok == true) await state.resetKhatamProgress();
              },
              child: const Text('Reset'),
            ),
        ],
      ),
      const SizedBox(height: 8),
      ...khatamJuzList.map((j) {
        final slots = state.juzSlotsDone(j.juz);
        final done = slots == 5;
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: done
                ? (isDark ? const Color(0xFF14382B) : const Color(0xFFE5F1EC))
                : cardBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: done ? const Color(0xFF3DA37F) : borderCol,
            ),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            leading: InkWell(
              onTap: () => state.toggleWholeJuz(j.juz),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: done
                      ? const Color(0xFF0E4D3A)
                      : const Color(0xFF0E4D3A).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: done
                    ? const Icon(Icons.check_rounded, color: Color(0xFFBEF264))
                    : Text(
                        '${j.juz}',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: isDark
                              ? const Color(0xFFBEF264)
                              : const Color(0xFF0E4D3A),
                        ),
                      ),
              ),
            ),
            title: Text(
              'Hari ${j.juz} • Juz ${j.juz} (${j.title})',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
            ),
            subtitle: Text(
              '${j.rangeLabel} • $slots/5 sesi',
              style: const TextStyle(fontSize: 11.5),
            ),
            trailing: FilledButton.tonal(
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                visualDensity: VisualDensity.compact,
              ),
              onPressed: () => _openSurah(
                j.startSurah,
                initialAyah: j.startAyah,
                juzHint: j.juz,
              ),
              child: const Text('Baca'),
            ),
          ),
        );
      }),
    ];
  }

  List<Widget> _buildSurahListView(
    BuildContext context,
    bool isDark,
    Color cardBg,
    Color borderCol,
  ) {
    final q = _searchQuery.trim().toLowerCase();
    final list = q.isEmpty
        ? allQuranSurahs
        : allQuranSurahs.where((s) {
            return s.name.toLowerCase().contains(q) ||
                s.meaning.toLowerCase().contains(q) ||
                s.number.toString() == q ||
                'juz ${s.juz}'.contains(q);
          }).toList();

    return [
      TextField(
        decoration: InputDecoration(
          hintText: 'Cari 114 Surah (contoh: Yasin, Al-Kahfi, 18, Juz 30)...',
          prefixIcon: const Icon(Icons.search_rounded),
          filled: true,
          fillColor: cardBg,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: borderCol),
          ),
        ),
        onChanged: (v) => setState(() => _searchQuery = v),
      ),
      const SizedBox(height: 12),
      ...list.map(
        (s) => Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderCol),
          ),
          child: ListTile(
            onTap: () => _openSurah(s.number, juzHint: s.juz),
            leading: Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFF0E4D3A).withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Text(
                '${s.number}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: isDark
                      ? const Color(0xFFBEF264)
                      : const Color(0xFF0E4D3A),
                ),
              ),
            ),
            title: Text(
              s.name,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
            ),
            subtitle: Text(
              '${s.meaning} • ${s.ayahCount} Ayat • Juz ${s.juz}',
              style: const TextStyle(fontSize: 12),
            ),
            trailing: Text(
              s.arabic,
              style: TextStyle(
                fontSize: 20,
                color: isDark ? const Color(0xFFF6DCA3) : const Color(0xFF0E4D3A),
              ),
            ),
          ),
        ),
      ),
    ];
  }

  List<Widget> _buildQuoteView(
    BuildContext context,
    SakinahState state,
    bool isDark,
    Color cardBg,
    Color borderCol,
  ) {
    final quote = state.currentQuote;
    final isFav = state.isFavorite(quote.id);
    final favs = state.favoriteQuotes;

    return [
      const Text(
        "Quote Ayat Al-Qur'an",
        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 10),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: moodFilters.map((m) {
            final key = m['key']!;
            final active = state.selectedMood == key;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(m['label']!),
                selected: active,
                selectedColor: const Color(0xFF0E4D3A),
                labelStyle: TextStyle(
                  color: active
                      ? Colors.white
                      : (isDark ? Colors.white : const Color(0xFF17231E)),
                  fontWeight: FontWeight.w700,
                ),
                onSelected: (_) => state.selectMood(key),
              ),
            );
          }).toList(),
        ),
      ),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0A3A2B), Color(0xFF155E47)],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    quote.mood.toUpperCase(),
                    style: const TextStyle(
                      color: Color(0xFFF6DCA3),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  quote.reference,
                  style: const TextStyle(
                    color: Color(0xFFF6DCA3),
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              quote.arabic,
              textAlign: TextAlign.right,
              textDirection: TextDirection.rtl,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                height: 1.9,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              quote.latin,
              style: const TextStyle(
                color: Color(0xFFF6DCA3),
                fontStyle: FontStyle.italic,
                fontSize: 13,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '"${quote.translation}"',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.94),
                fontSize: 15,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFD6A347),
                    foregroundColor: const Color(0xFF1F1606),
                  ),
                  onPressed: state.nextQuote,
                  icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                  label: const Text(
                    'Ayat Lainnya',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(color: Colors.white.withValues(alpha: 0.35)),
                  ),
                  onPressed: () => state.toggleFavoriteQuote(quote),
                  icon: Icon(
                    isFav ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                    size: 18,
                  ),
                  label: Text(isFav ? 'Tersimpan' : 'Favorit'),
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(color: Colors.white.withValues(alpha: 0.35)),
                  ),
                  onPressed: () async {
                    final sharePayload =
                        '${quote.arabic}\n\n"${quote.translation}"\n— ${quote.reference}\n(Sakinah)';
                    final shared = await NativeBridge.shareText(sharePayload);
                    if (!shared) {
                      await Clipboard.setData(ClipboardData(text: sharePayload));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Ayat Al-Qur'an disalin ke clipboard."),
                          ),
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.share_rounded, size: 18),
                  label: const Text('Bagikan'),
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 18),
      Text(
        'Ayat Favorit Tersimpan (${favs.length})',
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 8),
      if (favs.isEmpty)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderCol),
          ),
          child: const Text(
            'Belum ada ayat favorit. Ketuk "Favorit" pada ayat di atas untuk menyimpannya.',
            style: TextStyle(fontSize: 13),
          ),
        )
      else
        ...favs.map(
          (f) => Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderCol),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(
                      f.reference,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0E4D3A),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => state.toggleFavoriteQuote(f),
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    ),
                  ],
                ),
                Text(
                  f.arabic,
                  textAlign: TextAlign.right,
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(fontSize: 18, height: 1.7),
                ),
                const SizedBox(height: 6),
                Text('"${f.translation}"', style: const TextStyle(fontSize: 13)),
              ],
            ),
          ),
        ),
    ];
  }
}
