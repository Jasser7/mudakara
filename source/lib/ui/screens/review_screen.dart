import 'package:material_ui/material_ui.dart';

import '../../core/srs.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../widgets/common.dart';

/// One study session over a fixed queue of cards. Grading a card reschedules it
/// and moves to the next one; the last card shows the session summary.
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({
    super.key,
    required this.store,
    required this.queue,
    required this.title,
    this.revealFirst = false,
  });

  final StudyStore store;
  final List<Flashcard> queue;
  final String title;

  /// Shows the answer straight away. Used by the screenshot entrypoint only.
  final bool revealFirst;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  final Scheduler _scheduler = const Scheduler();
  int _index = 0;
  late bool _revealed = widget.revealFirst;
  int _graded = 0;
  int _goodOrEasy = 0;

  bool get _finished => _index >= widget.queue.length;
  Flashcard get _card => widget.queue[_index];

  Future<void> _grade(Grade grade) async {
    await widget.store.grade(_card.id, grade);
    setState(() {
      _graded += 1;
      if (grade == Grade.good || grade == Grade.easy) _goodOrEasy += 1;
      _index += 1;
      _revealed = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title, style: Theme.of(context).textTheme.titleMedium),
        leading: IconButton(
          tooltip: 'قفل',
          icon: const Icon(Icons.close_rounded, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: _finished ? _summary(context, dark) : _session(context, dark),
    );
  }

  Widget _summary(BuildContext context, bool dark) {
    final percent = _graded == 0 ? 0 : ((_goodOrEasy * 100) / _graded).round();
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 74,
            height: 74,
            decoration: BoxDecoration(
              color: dark ? const Color(0xFF12312C) : Palette.brandSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_rounded, size: 34, color: Palette.brand),
          ),
          const SizedBox(height: 16),
          Text('خلصت الجلسة', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 6),
          Text('راجعت $_graded كارت، $percent% منهم كنت فاكرهم',
              textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 20),
          Panel(
            child: Row(
              children: [
                StatTile(value: '$percent%', label: 'استرجاع', color: Palette.brand),
                const SizedBox(width: 9),
                StatTile(
                    value: '${widget.store.streak}',
                    label: 'يوم متتالي',
                    color: Palette.amber,
                    icon: Icons.local_fire_department_rounded),
              ],
            ),
          ),
          const SizedBox(height: 22),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('رجوع للديكس'),
          ),
        ],
      ),
    );
  }

  Widget _session(BuildContext context, bool dark) {
    final card = _card;
    final intervals = _scheduler.previewIntervals(card);
    final progress = widget.queue.isEmpty ? 0.0 : _index / widget.queue.length;
    final muted = dark ? Palette.darkMuted : Palette.muted;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: Column(
            children: [
              Row(
                children: [
                  Text('${_index + 1} / ${widget.queue.length}',
                      style: Theme.of(context).textTheme.bodySmall),
                  const Spacer(),
                  if (card.isNew)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: dark ? const Color(0xFF2A2140) : Palette.violetSoft,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text('كارت جديد',
                          style: TextStyle(
                              fontFamily: 'PlexArabic',
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: Palette.violet)),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 5,
                  backgroundColor: dark ? const Color(0xFF24303E) : const Color(0xFFE6ECEF),
                  valueColor: const AlwaysStoppedAnimation(Palette.brand),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Panel(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionLabel('السؤال'),
                      const SizedBox(height: 10),
                      Text(card.front,
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontSize: 19, height: 1.7)),
                    ],
                  ),
                ),
                if (_revealed) ...[
                  const SizedBox(height: 12),
                  Panel(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SectionLabel('الإجابة'),
                        const SizedBox(height: 10),
                        Text(card.back,
                            style: Theme.of(context)
                                .textTheme
                                .bodyLarge
                                ?.copyWith(fontSize: 14.5, height: 1.85)),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          decoration: BoxDecoration(
            color: dark ? Palette.darkSurface : Palette.surface,
            border: Border(top: BorderSide(color: dark ? Palette.darkLine : Palette.line)),
          ),
          child: _revealed
              ? Row(
                  children: [
                    for (final grade in Grade.values) ...[
                      if (grade != Grade.values.first) const SizedBox(width: 7),
                      Expanded(child: _gradeButton(context, grade, intervals[grade] ?? 0, dark)),
                    ],
                  ],
                )
              : Column(
                  children: [
                    Text('فاكر الإجابة؟', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: muted)),
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: () => setState(() => _revealed = true),
                      child: const Text('اعرض الإجابة'),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _gradeButton(BuildContext context, Grade grade, int intervalDays, bool dark) {
    final color = switch (grade) {
      Grade.again => Palette.red,
      Grade.hard => Palette.amber,
      Grade.good => Palette.brand,
      Grade.easy => Palette.green,
    };
    final when = intervalDays == 0
        ? 'تاني'
        : intervalDays == 1
            ? 'بكرة'
            : intervalDays == 2
                ? 'بعد يومين'
                : intervalDays <= 10
                    ? 'بعد $intervalDays أيام'
                    : 'بعد $intervalDays يوم';
    return InkWell(
      onTap: () => _grade(grade),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: color.withValues(alpha: dark ? 0.18 : 0.09),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Column(
          children: [
            Text(grade.label,
                style: TextStyle(
                    fontFamily: 'PlexArabic',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: color)),
            const SizedBox(height: 2),
            Text(when,
                style: TextStyle(
                    fontFamily: 'PlexArabic', fontSize: 10, color: color.withValues(alpha: 0.85))),
          ],
        ),
      ),
    );
  }
}
