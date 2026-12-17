import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mudakara/core/dates.dart';
import 'package:mudakara/core/srs.dart';
import 'package:mudakara/core/theme.dart';
import 'package:mudakara/data/models.dart';
import 'package:mudakara/data/store.dart';
import 'package:mudakara/ui/screens/deck_screen.dart';
import 'package:mudakara/ui/screens/home_screen.dart';
import 'package:mudakara/ui/screens/review_screen.dart';

final today = DateTime(2026, 12, 17);
final todayNumber = dayNumber(today);

Deck deck({String id = 'd1', String title = 'ديك'}) =>
    Deck(id: id, title: title, createdAt: DateTime(2026, 1, 1));

Flashcard card({
  String id = 'c1',
  String deckId = 'd1',
  String front = 'سؤال؟',
  String back = 'إجابة',
  int reps = 0,
  int intervalDays = 0,
  double ease = 2.5,
  int? dueDay,
  int lapses = 0,
}) =>
    Flashcard(
      id: id,
      deckId: deckId,
      front: front,
      back: back,
      reps: reps,
      intervalDays: intervalDays,
      ease: ease,
      lapses: lapses,
      dueDay: dueDay ?? todayNumber,
    );

Widget wrap(StudyStore store) => MaterialApp(
      theme: buildTheme(),
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
      home: HomeScreen(store: store),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('scheduler', () {
    const scheduler = Scheduler();

    test('a new card graded good comes back tomorrow', () {
      final next = scheduler.apply(card(), Grade.good, todayNumber);
      expect(next.intervalDays, 1);
      expect(next.dueDay, todayNumber + 1);
      expect(next.reps, 1);
      expect(next.ease, 2.5);
    });

    test('a second good jumps to three days, then multiplies by ease', () {
      final second = scheduler.apply(card(reps: 1, intervalDays: 1), Grade.good, todayNumber);
      expect(second.intervalDays, 3);
      final third = scheduler.apply(card(reps: 2, intervalDays: 3), Grade.good, todayNumber);
      expect(third.intervalDays, 8);
    });

    test('again brings the card back today, drops ease and counts a lapse', () {
      final next = scheduler.apply(
        card(reps: 4, intervalDays: 20, ease: 2.5),
        Grade.again,
        todayNumber,
      );
      expect(next.intervalDays, 0);
      expect(next.dueDay, todayNumber);
      expect(next.lapses, 1);
      expect(next.ease, closeTo(2.3, 0.001));
    });

    test('ease never leaves 1.3 - 3.0', () {
      var weak = card(ease: 1.35);
      for (var i = 0; i < 5; i++) {
        weak = scheduler.apply(weak, Grade.again, todayNumber);
      }
      expect(weak.ease, 1.3);
      var strong = card(ease: 2.95);
      for (var i = 0; i < 5; i++) {
        strong = scheduler.apply(strong, Grade.easy, todayNumber);
      }
      expect(strong.ease, 3.0);
    });

    test('easy stretches the interval further than good', () {
      final good = scheduler.apply(card(reps: 3, intervalDays: 10), Grade.good, todayNumber);
      final easy = scheduler.apply(card(reps: 3, intervalDays: 10), Grade.easy, todayNumber);
      expect(easy.intervalDays, greaterThan(good.intervalDays));
    });

    test('intervals never fall below one day except for again', () {
      for (final grade in [Grade.hard, Grade.good, Grade.easy]) {
        final next = scheduler.apply(card(reps: 1, intervalDays: 1), grade, todayNumber);
        expect(next.intervalDays, greaterThanOrEqualTo(1));
        expect(next.dueDay, greaterThan(todayNumber));
      }
    });

    test('preview matches what applying the grade would do', () {
      final preview = scheduler.previewIntervals(card(reps: 2, intervalDays: 4));
      for (final grade in Grade.values) {
        expect(preview[grade],
            scheduler.apply(card(reps: 2, intervalDays: 4), grade, 0).intervalDays);
      }
    });
  });

  group('queue and streaks', () {
    test('due cards come before new ones, oldest due first', () {
      final cards = [
        card(id: 'new1', dueDay: todayNumber),
        card(id: 'late', reps: 2, dueDay: todayNumber - 5),
        card(id: 'today', reps: 1, dueDay: todayNumber),
        card(id: 'future', reps: 3, dueDay: todayNumber + 3),
      ];
      final queue = studyQueue(cards, todayNumber);
      expect(queue.map((item) => item.id), ['late', 'today', 'new1']);
    });

    test('the daily new limit caps how many new cards enter the queue', () {
      final cards = List.generate(20, (index) => card(id: 'n$index'));
      expect(studyQueue(cards, todayNumber, newLimit: 5).length, 5);
      expect(studyQueue(cards, todayNumber, newLimit: 0).length, 0);
    });

    test('streak counts consecutive days and survives an unfinished today', () {
      expect(streakLength([], todayNumber), 0);
      expect(streakLength([todayNumber], todayNumber), 1);
      expect(streakLength([todayNumber, todayNumber - 1, todayNumber - 2], todayNumber), 3);
      expect(streakLength([todayNumber - 1, todayNumber - 2], todayNumber), 2);
      expect(streakLength([todayNumber - 2, todayNumber - 3], todayNumber), 0);
    });

    test('retention counts good and easy reviews only', () {
      final log = [
        ReviewLog(cardId: 'a', day: todayNumber, grade: Grade.good),
        ReviewLog(cardId: 'b', day: todayNumber, grade: Grade.again),
        ReviewLog(cardId: 'c', day: todayNumber, grade: Grade.easy),
        ReviewLog(cardId: 'd', day: todayNumber, grade: Grade.hard),
      ];
      expect(retentionPercent(log), 50);
      expect(retentionPercent([]), 0);
    });

    test('the weekly window puts today last and ignores older reviews', () {
      final log = [
        ReviewLog(cardId: 'a', day: todayNumber, grade: Grade.good),
        ReviewLog(cardId: 'b', day: todayNumber, grade: Grade.good),
        ReviewLog(cardId: 'c', day: todayNumber - 3, grade: Grade.good),
        ReviewLog(cardId: 'd', day: todayNumber - 30, grade: Grade.good),
      ];
      final week = reviewDaysWindow(log, todayNumber);
      expect(week.length, 7);
      expect(week.last, 2);
      expect(week[3], 1);
      expect(week.reduce((a, b) => a + b), 3);
    });
  });

  group('store', () {
    test('grading a card reschedules it and logs the review', () async {
      final store = StudyStore()
        ..seed(decks: [deck()], cards: [card()], today: today);
      final updated = await store.grade('c1', Grade.good, now: today);
      expect(updated!.intervalDays, 1);
      expect(store.log.length, 1);
      expect(store.reviewsToday, 1);
      expect(store.streak, 1);
      expect(store.dueToday(), 0);
    });

    test('the queue respects the daily new limit and the deck filter', () {
      final store = StudyStore()
        ..seed(
          decks: [deck(), deck(id: 'd2', title: 'تاني')],
          cards: [
            card(id: 'a'),
            card(id: 'b'),
            card(id: 'c', deckId: 'd2'),
            card(id: 'due', reps: 1, dueDay: todayNumber - 1),
          ],
          today: today,
        );
      expect(store.queue().length, 4);
      expect(store.queue(deckId: 'd2').map((item) => item.id), ['c']);
      expect(store.dueToday(), 1);
    });

    test('adding and deleting cards and decks keeps the store consistent', () async {
      final store = StudyStore()..seed(decks: [deck()], cards: [], today: today);
      final added = await store.addCard(deckId: 'd1', front: ' سؤال ', back: ' إجابة ');
      expect(added.front, 'سؤال');
      expect(store.cardsOf('d1').length, 1);
      await store.deleteCard(added.id);
      expect(store.cardsOf('d1'), isEmpty);
      await store.deleteDeck('d1');
      expect(store.decks, isEmpty);
    });

    test('everything survives a reload from storage', () async {
      final store = StudyStore()..seed(decks: [deck()], cards: [card()], today: today);
      await store.grade('c1', Grade.easy, now: today);
      await store.addCard(deckId: 'd1', front: 'س2', back: 'ج2');

      final reloaded = StudyStore();
      await reloaded.load(now: today);
      expect(reloaded.decks.length, 1);
      expect(reloaded.cards.length, 2);
      expect(reloaded.log.length, 1);
      expect(reloaded.cards.firstWhere((item) => item.id == 'c1').intervalDays, 3);
      expect(reloaded.streak, 1);
    });

    test('a fresh install gets the starter decks, a corrupt one does not', () async {
      final fresh = StudyStore();
      await fresh.load(now: today);
      expect(fresh.decks.length, greaterThanOrEqualTo(2));
      expect(fresh.cards.length, greaterThanOrEqualTo(30));
      expect(fresh.queue().length, greaterThan(0));

      SharedPreferences.setMockInitialValues({'mudakara.v1': 'not json'});
      final corrupt = StudyStore();
      await corrupt.load(now: today);
      expect(corrupt.decks, isEmpty);
    });
  });

  group('ui', () {
    testWidgets('home shows the daily review card and the decks', (tester) async {
      final store = StudyStore()
        ..seed(
          decks: [deck(title: 'مقابلات Flutter')],
          cards: [card(front: 'إيه هو الـ Key؟')],
          today: today,
        );
      await tester.pumpWidget(wrap(store));
      await tester.pumpAndSettle();
      expect(find.text('مراجعة النهاردة'), findsOneWidget);
      expect(find.text('مقابلات Flutter'), findsOneWidget);
      expect(find.textContaining('ابدأ'), findsOneWidget);
    });

    testWidgets('reviewing a card reveals the answer and grades it', (tester) async {
      final store = StudyStore()
        ..seed(decks: [deck()], cards: [card(front: 'إيه الـ Key؟', back: 'بيميز الودجت')], today: today);
      await tester.pumpWidget(MaterialApp(
        theme: buildTheme(),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: ReviewScreen(store: store, queue: store.queue(), title: 'مراجعة'),
      ));
      await tester.pumpAndSettle();
      expect(find.text('إيه الـ Key؟'), findsOneWidget);
      expect(find.text('بيميز الودجت'), findsNothing);
      await tester.tap(find.text('اعرض الإجابة'));
      await tester.pumpAndSettle();
      expect(find.text('بيميز الودجت'), findsOneWidget);
      await tester.tap(find.text('تمام'));
      await tester.pumpAndSettle();
      expect(find.text('خلصت الجلسة'), findsOneWidget);
      expect(store.log.single.grade, Grade.good);
      expect(store.streak, 1);
    });

    testWidgets('the stats tab shows the streak and retention', (tester) async {
      final store = StudyStore()
        ..seed(
          decks: [deck()],
          cards: [card()],
          log: [
            ReviewLog(cardId: 'c1', day: todayNumber, grade: Grade.good),
            ReviewLog(cardId: 'c1', day: todayNumber - 1, grade: Grade.again),
          ],
          today: today,
        );
      await tester.pumpWidget(wrap(store));
      await tester.pumpAndSettle();
      await tester.tap(find.text('الإحصائيات'));
      await tester.pumpAndSettle();
      expect(find.text('نسبة الاسترجاع'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('آخر ٧ أيام'), findsOneWidget);
    });

    testWidgets('the deck screen lists its cards and its review button', (tester) async {
      final store = StudyStore()
        ..seed(decks: [deck(title: 'ديكي')], cards: [card(front: 'كارت واحد')], today: today);
      await tester.pumpWidget(MaterialApp(
        theme: buildTheme(),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: DeckScreen(store: store, deckId: 'd1'),
      ));
      await tester.pumpAndSettle();
      expect(find.text('ديكي'), findsOneWidget);
      expect(find.text('كارت واحد'), findsOneWidget);
      expect(find.textContaining('راجع'), findsWidgets);
    });
  });
}
