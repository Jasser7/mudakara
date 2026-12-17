import '../data/models.dart';

/// The scheduler: given a card and the grade the user picked, when does the card
/// come back?
///
/// It is SM-2 in spirit but simpler and fully deterministic, which keeps it
/// testable: the ease factor moves with the grade, and the interval multiplies
/// by the ease (a little more for "easy", a little less for "hard"). A card
/// graded "again" drops back to today and counts as a lapse.
class Scheduler {
  const Scheduler();

  static const minEase = 1.3;
  static const maxEase = 3.0;

  /// The card after grading. [today] is a day number.
  Flashcard apply(Flashcard card, Grade grade, int today) {
    switch (grade) {
      case Grade.again:
        return card.copyWith(
          ease: _clamp(card.ease - 0.2),
          intervalDays: 0,
          reps: card.reps + 1,
          lapses: card.lapses + 1,
          dueDay: today,
          lastReviewDay: today,
        );
      case Grade.hard:
        final next = card.intervalDays == 0 ? 1 : _round(card.intervalDays * 1.2);
        return card.copyWith(
          ease: _clamp(card.ease - 0.15),
          intervalDays: next,
          reps: card.reps + 1,
          dueDay: today + next,
          lastReviewDay: today,
        );
      case Grade.good:
        final next = card.intervalDays == 0
            ? 1
            : card.intervalDays == 1
                ? 3
                : _round(card.intervalDays * card.ease);
        return card.copyWith(
          intervalDays: next,
          reps: card.reps + 1,
          dueDay: today + next,
          lastReviewDay: today,
        );
      case Grade.easy:
        final next = card.intervalDays == 0
            ? 3
            : _round(card.intervalDays * card.ease * 1.3);
        return card.copyWith(
          ease: _clamp(card.ease + 0.15),
          intervalDays: next,
          reps: card.reps + 1,
          dueDay: today + next,
          lastReviewDay: today,
        );
    }
  }

  /// What each button would do, so the UI can show "بكرة" / "بعد 6 أيام" on it.
  Map<Grade, int> previewIntervals(Flashcard card) => {
        for (final grade in Grade.values) grade: apply(card, grade, 0).intervalDays,
      };

  static double _clamp(double value) => value.clamp(minEase, maxEase);

  static int _round(num value) => value.round().clamp(1, 3650);
}

/// The cards to study today, in the order to study them: cards that are due
/// first (oldest due first), then new cards up to [newLimit].
List<Flashcard> studyQueue(List<Flashcard> cards, int today, {int newLimit = 15}) {
  final due = cards.where((card) => !card.isNew && card.dueDay <= today).toList()
    ..sort((a, b) => a.dueDay.compareTo(b.dueDay));
  final fresh = cards.where((card) => card.isNew).toList()
    ..sort((a, b) => a.dueDay.compareTo(b.dueDay));
  return [...due, ...fresh.take(newLimit)];
}

/// Consecutive days with at least one review, ending today or yesterday.
///
/// Yesterday counts as the end of the streak because a streak is only broken
/// once a whole day passes with no review: opening the app in the morning still
/// shows yesterday's streak.
int streakLength(Iterable<int> reviewDays, int today) {
  final days = reviewDays.toSet();
  if (days.isEmpty) return 0;
  var cursor = days.contains(today) ? today : today - 1;
  if (!days.contains(cursor)) return 0;
  var length = 0;
  while (days.contains(cursor)) {
    length += 1;
    cursor -= 1;
  }
  return length;
}

/// Reviews per day for the last [days] days, oldest first, as day numbers.
List<int> reviewDaysWindow(Iterable<ReviewLog> log, int today, {int days = 7}) {
  final counts = List<int>.filled(days, 0);
  for (final entry in log) {
    final offset = today - entry.day;
    if (offset >= 0 && offset < days) counts[days - 1 - offset] += 1;
  }
  return counts;
}

/// Share of reviews graded good or easy, as a percentage.
int retentionPercent(Iterable<ReviewLog> log) {
  final entries = log.toList();
  if (entries.isEmpty) return 0;
  final good = entries.where((entry) => entry.grade == Grade.good || entry.grade == Grade.easy).length;
  return ((good * 100) / entries.length).round();
}
