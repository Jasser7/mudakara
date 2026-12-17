import 'package:material_ui/material_ui.dart';

import '../../core/dates.dart';
import '../../core/theme.dart';
import '../../data/store.dart';
import '../widgets/common.dart';
import 'deck_screen.dart';
import 'review_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.store, this.initialTab = 0});

  final StudyStore store;
  final int initialTab;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late int _tab = widget.initialTab;

  void _startReview() {
    final queue = widget.store.queue();
    if (queue.isEmpty) return;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ReviewScreen(store: widget.store, queue: queue, title: 'مراجعة النهاردة'),
    ));
  }

  Future<void> _addDeck() async {
    final title = TextEditingController();
    final description = TextEditingController();
    final created = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('ديك جديد', style: TextStyle(fontFamily: 'PlexArabic')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: title,
              autofocus: true,
              style: const TextStyle(fontFamily: 'PlexArabic'),
              decoration: const InputDecoration(hintText: 'اسم الديك، مثال: مقابلات Dart'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: description,
              style: const TextStyle(fontFamily: 'PlexArabic'),
              decoration: const InputDecoration(hintText: 'وصف قصير (اختياري)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('إلغاء', style: TextStyle(fontFamily: 'PlexArabic')),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('ضيف',
                style: TextStyle(fontFamily: 'PlexArabic', fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
    if (created != true || title.text.trim().isEmpty) return;
    await widget.store.addDeck(title.text, description: description.text);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final store = widget.store;
        final dark = Theme.of(context).brightness == Brightness.dark;
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 8, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_tab == 0 ? 'مذاكرة' : 'الإحصائيات',
                                style: Theme.of(context).textTheme.headlineMedium),
                            const SizedBox(height: 2),
                            Text(arabicDate(fromDayNumber(store.today)),
                                style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: dark ? const Color(0xFF3A2C15) : Palette.amberSoft,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.local_fire_department_rounded,
                                size: 15, color: Palette.amber),
                            const SizedBox(width: 4),
                            Text('${store.streak} يوم',
                                style: const TextStyle(
                                    fontFamily: 'PlexArabic',
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: Palette.amber)),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: dark ? 'وضع النهار' : 'وضع الليل',
                        icon: Icon(dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                            size: 20),
                        onPressed: () => store.setDark(!dark),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: IndexedStack(
                    index: _tab,
                    children: [_decksTab(context, dark), _statsTab(context, dark)],
                  ),
                ),
              ],
            ),
          ),
          floatingActionButton: _tab == 0
              ? FloatingActionButton.extended(
                  onPressed: _addDeck,
                  backgroundColor: Palette.brand,
                  foregroundColor: Colors.white,
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: const Text('ديك جديد',
                      style: TextStyle(fontFamily: 'PlexArabic', fontWeight: FontWeight.w600)),
                )
              : null,
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (index) => setState(() => _tab = index),
            backgroundColor: dark ? Palette.darkSurface : Palette.surface,
            indicatorColor: dark ? const Color(0xFF24303E) : Palette.brandSoft,
            height: 66,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            destinations: const [
              NavigationDestination(
                  icon: Icon(Icons.style_outlined, size: 20), label: 'الديكس'),
              NavigationDestination(
                  icon: Icon(Icons.bar_chart_rounded, size: 20), label: 'الإحصائيات'),
            ],
          ),
        );
      },
    );
  }

  Widget _decksTab(BuildContext context, bool dark) {
    final store = widget.store;
    final due = store.dueToday();
    final fresh = store.newToday();
    final total = due + fresh;
    final muted = dark ? Palette.darkMuted : Palette.muted;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0F766E), Color(0xFF0E9F8A)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('مراجعة النهاردة',
                  style: TextStyle(
                      fontFamily: 'PlexArabic',
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white)),
              const SizedBox(height: 4),
              Text(
                total == 0
                    ? 'خلصت كل حاجة النهاردة، ارجع بكرة.'
                    : '$due مستني مراجعة و $fresh كارت جديد',
                style: TextStyle(
                    fontFamily: 'PlexArabic', fontSize: 12, color: Colors.white.withValues(alpha: 0.9)),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: total == 0 ? null : _startReview,
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF0F766E),
                        disabledBackgroundColor: Colors.white.withValues(alpha: 0.35),
                        disabledForegroundColor: Colors.white,
                      ),
                      child: Text(total == 0 ? 'تمام' : 'ابدأ ($total)'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const SectionLabel('الديكس'),
        const SizedBox(height: 8),
        if (store.decks.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 30),
            child: EmptyState(
              icon: Icons.style_outlined,
              title: 'مفيش ديكس',
              body: 'اعمل ديك جديد وابدأ ضيف كروت.',
            ),
          )
        else
          ...store.decks.map((deck) {
            final progress = store.progressOf(deck);
            return Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => DeckScreen(store: store, deckId: deck.id),
                )),
                child: Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(deck.title, style: Theme.of(context).textTheme.titleMedium),
                                const SizedBox(height: 2),
                                Text(
                                  '${progress.total} كارت · ${progress.due} مستني · ${progress.fresh} جديد',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(color: muted),
                                ),
                              ],
                            ),
                          ),
                          if (progress.due > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: dark ? const Color(0xFF12312C) : Palette.brandSoft,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text('${progress.due}',
                                  style: const TextStyle(
                                      fontFamily: 'PlexArabic',
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: Palette.brand)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: progress.percentDone / 100,
                          minHeight: 6,
                          backgroundColor: dark ? const Color(0xFF24303E) : const Color(0xFFE6ECEF),
                          valueColor: const AlwaysStoppedAnimation(Palette.brand),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _statsTab(BuildContext context, bool dark) {
    final store = widget.store;
    final muted = dark ? Palette.darkMuted : Palette.muted;
    final week = store.lastSevenDays;
    final peak = week.isEmpty ? 0 : week.reduce((a, b) => a > b ? a : b);
    final maxWeek = peak == 0 ? 1 : peak;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        Row(
          children: [
            StatTile(
                value: '${store.streak}',
                label: 'يوم متتالي',
                color: Palette.amber,
                icon: Icons.local_fire_department_rounded),
            const SizedBox(width: 9),
            StatTile(
                value: '${store.reviewsToday}', label: 'مراجعة النهاردة', color: Palette.brand),
          ],
        ),
        const SizedBox(height: 9),
        Row(
          children: [
            StatTile(value: '${store.retention}%', label: 'نسبة الاسترجاع', color: Palette.green),
            const SizedBox(width: 9),
            StatTile(value: '${store.totalReviews}', label: 'إجمالي المراجعات', color: Palette.violet),
          ],
        ),
        const SizedBox(height: 20),
        const SectionLabel('آخر ٧ أيام'),
        const SizedBox(height: 10),
        Panel(
          child: SizedBox(
            height: 118,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var index = 0; index < week.length; index++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text('${week[index]}', style: Theme.of(context).textTheme.bodySmall),
                          const SizedBox(height: 4),
                          Container(
                            height: 10 + (week[index] / maxWeek) * 58,
                            decoration: BoxDecoration(
                              color: week[index] == 0
                                  ? (dark ? const Color(0xFF24303E) : const Color(0xFFE6ECEF))
                                  : Palette.brand.withValues(alpha: 0.9),
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            weekdayShort[
                                fromDayNumber(store.today - (week.length - 1 - index)).weekday - 1],
                            style: TextStyle(
                                fontFamily: 'PlexArabic', fontSize: 9.5, color: muted),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        const SectionLabel('تقدّم الديكس'),
        const SizedBox(height: 10),
        ...store.decks.map((deck) {
          final progress = store.progressOf(deck);
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(deck.title, style: Theme.of(context).textTheme.bodyMedium),
                    const Spacer(),
                    Text('${progress.learned}/${progress.total} · ${progress.percentDone}%',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: muted)),
                  ],
                ),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress.percentDone / 100,
                    minHeight: 7,
                    backgroundColor: dark ? const Color(0xFF24303E) : const Color(0xFFE6ECEF),
                    valueColor: const AlwaysStoppedAnimation(Palette.brand),
                  ),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 8),
        const SectionLabel('إعدادات'),
        const SizedBox(height: 10),
        Panel(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('كروت جديدة في اليوم', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text('${store.newPerDay} كارت',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: muted)),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'قلل',
                icon: const Icon(Icons.remove_circle_outline, size: 22),
                onPressed: () => store.setNewPerDay(store.newPerDay - 5),
              ),
              IconButton(
                tooltip: 'زود',
                icon: const Icon(Icons.add_circle_outline, size: 22),
                onPressed: () => store.setNewPerDay(store.newPerDay + 5),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
