import 'package:material_ui/material_ui.dart';

import '../../core/dates.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../widgets/common.dart';
import 'card_editor.dart';
import 'review_screen.dart';

class DeckScreen extends StatelessWidget {
  const DeckScreen({super.key, required this.store, required this.deckId});

  final StudyStore store;
  final String deckId;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final matches = store.decks.where((deck) => deck.id == deckId);
        if (matches.isEmpty) return const Scaffold(body: SizedBox.shrink());
        final deck = matches.first;
        final dark = Theme.of(context).brightness == Brightness.dark;
        final cards = store.cardsOf(deck.id);
        final progress = store.progressOf(deck);
        final queue = store.queue(deckId: deck.id);

        return Scaffold(
          appBar: AppBar(
            title: Text(deck.title, style: Theme.of(context).textTheme.titleLarge),
            actions: [
              IconButton(
                tooltip: 'مسح الديك',
                icon: const Icon(Icons.delete_outline_rounded, size: 20),
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (dialogContext) => AlertDialog(
                      title: const Text('تمسح الديك؟', style: TextStyle(fontFamily: 'PlexArabic')),
                      content: Text('كل كروت «${deck.title}» هتتشال.',
                          style: const TextStyle(fontFamily: 'PlexArabic')),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(dialogContext).pop(false),
                          child: const Text('لا', style: TextStyle(fontFamily: 'PlexArabic')),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(dialogContext).pop(true),
                          child: const Text('امسح',
                              style: TextStyle(fontFamily: 'PlexArabic', color: Palette.red)),
                        ),
                      ],
                    ),
                  );
                  if (ok != true) return;
                  await store.deleteDeck(deck.id);
                  if (context.mounted) Navigator.of(context).pop();
                },
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => CardEditorScreen(store: store, deckId: deck.id),
            )),
            backgroundColor: Palette.brand,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add_rounded, size: 20),
            label: const Text('كارت جديد',
                style: TextStyle(fontFamily: 'PlexArabic', fontWeight: FontWeight.w600)),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
            children: [
              if (deck.description.isNotEmpty) ...[
                Text(deck.description, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 12),
              ],
              Panel(
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${progress.total} كارت', style: Theme.of(context).textTheme.titleMedium),
                              const SizedBox(height: 3),
                              Text(
                                '${progress.due} مستني مراجعة · ${progress.fresh} جديد · ${progress.learned} بدأت',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: dark ? Palette.darkMuted : Palette.muted),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 54,
                          height: 54,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              SizedBox(
                                width: 54,
                                height: 54,
                                child: CircularProgressIndicator(
                                  value: progress.percentDone / 100,
                                  strokeWidth: 5,
                                  backgroundColor:
                                      dark ? const Color(0xFF24303E) : const Color(0xFFE6ECEF),
                                  valueColor: const AlwaysStoppedAnimation(Palette.brand),
                                  strokeCap: StrokeCap.round,
                                ),
                              ),
                              Text('${progress.percentDone}%',
                                  style: const TextStyle(
                                      fontFamily: 'PlexArabic',
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: Palette.brand)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: queue.isEmpty
                          ? null
                          : () => Navigator.of(context).push(MaterialPageRoute(
                                builder: (_) =>
                                    ReviewScreen(store: store, queue: queue, title: deck.title),
                              )),
                      child: Text(queue.isEmpty ? 'مفيش حاجة للمراجعة النهاردة' : 'راجع ${queue.length} كارت'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const SectionLabel('الكروت'),
              const SizedBox(height: 8),
              if (cards.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 30),
                  child: EmptyState(
                    icon: Icons.style_outlined,
                    title: 'الديك فاضي',
                    body: 'ضيف أول كارت بالزرار اللي تحت.',
                  ),
                )
              else
                ...cards.map((card) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) =>
                              CardEditorScreen(store: store, deckId: deck.id, card: card),
                        )),
                        child: Panel(
                          padding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(card.front,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodyLarge),
                              const SizedBox(height: 5),
                              Text(_cardStatus(card),
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(color: dark ? Palette.darkMuted : Palette.muted)),
                            ],
                          ),
                        ),
                      ),
                    )),
            ],
          ),
        );
      },
    );
  }

  String _cardStatus(Flashcard card) {
    if (card.isNew) return 'جديد · لسه متراجعش';
    final due = card.dueDay;
    final today = store.today;
    if (due <= today) return 'مستني مراجعة النهاردة · فاصل ${card.intervalDays} يوم';
    return 'المراجعة ${relativeDay(fromDayNumber(today), fromDayNumber(due))} · فاصل ${card.intervalDays} يوم';
  }
}
