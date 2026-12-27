import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/quran_data.dart';
import '../services/native_bridge.dart';
import '../state/sakinah_state.dart';

class QuotesScreen extends StatelessWidget {
  const QuotesScreen({super.key, required this.state});

  final SakinahState state;

  @override
  Widget build(BuildContext context) {
    final quote = state.currentQuote;
    final isFav = state.isFavorite(quote.id);
    final favs = state.favoriteQuotes;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        const Text(
          "Quote Ayat Al-Qur'an",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: Color(0xFF093528),
          ),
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
                    color: active ? Colors.white : const Color(0xFF17231E),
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
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0E4D3A).withValues(alpha: 0.25),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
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
        const SizedBox(height: 22),
        Text(
          'Ayat Favorit (${favs.length})',
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: Color(0xFF093528),
          ),
        ),
        const SizedBox(height: 10),
        if (favs.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2DCCB)),
            ),
            child: const Text(
              'Belum ada ayat favorit. Tekan tombol Favorit untuk menyimpan ayat pilihanmu dan menyinkronkannya ke akun Google.',
              style: TextStyle(color: Color(0xFF5A6B63), fontSize: 13.5),
            ),
          )
        else
          ...favs.map(
            (fq) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2DCCB)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    fq.arabic,
                    textAlign: TextAlign.right,
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(
                      fontSize: 19,
                      color: Color(0xFF093528),
                      height: 1.8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '"${fq.translation}"',
                    style: const TextStyle(fontSize: 13.5, height: 1.5),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        fq.reference,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0E4D3A),
                          fontSize: 12.5,
                        ),
                      ),
                      TextButton(
                        onPressed: () => state.toggleFavoriteQuote(fq),
                        child: const Text(
                          'Hapus',
                          style: TextStyle(color: Color(0xFFB43E34)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
