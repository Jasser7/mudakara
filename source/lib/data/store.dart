import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/dates.dart';
import '../core/srs.dart';
import 'models.dart';
import 'seed.dart';

/// Deck statistics for one deck row.
class DeckProgress {
  const DeckProgress({
    required this.deck,
    required this.total,
    required this.due,
    required this.fresh,
    required this.learned,
  });

  final Deck deck;
  final int total;
  final int due;
  final int fresh;
  final int learned;

  int get percentDone => total == 0 ? 0 : ((learned * 100) / total).round();
}

/// All of the app's state: decks, cards and the review log, kept in one JSON
/// document on the device so the app works offline with no account.
class StudyStore extends ChangeNotifier {
  StudyStore({this.storageKey = 'mudakara.v1'});

  final String storageKey;
  final List<Deck> _decks = [];
  final List<Flashcard> _cards = [];
  final List<ReviewLog> _log = [];
  final Scheduler _scheduler = const Scheduler();

  bool _loaded = false;
  bool _dark = false;
  int _today = dayNumber(DateTime.now());
  int _newPerDay = 15;

  List<Deck> get decks => List.unmodifiable(_decks);
  List<Flashcard> get cards => List.unmodifiable(_cards);
  List<ReviewLog> get log => List.unmodifiable(_log);
  bool get loaded => _loaded;
  bool get dark => _dark;
  int get today => _today;
  int get newPerDay => _newPerDay;

  Future<void> load({DateTime? now}) async {
    _today = dayNumber(now ?? DateTime.now());
    final prefs = await SharedPreferences.getInstance();
    _dark = prefs.getBool('$storageKey.dark') ?? false;
    _newPerDay = prefs.getInt('$storageKey.newPerDay') ?? 15;
    final raw = prefs.getString(storageKey);
    _decks.clear();
    _cards.clear();
    _log.clear();
    final data = decode(raw);
    if (data == null) {
      _seedStarterDecks();
      await _save();
    } else {
      _decks.addAll(data.decks);
      _cards.addAll(data.cards);
      _log.addAll(data.log);
    }
    _loaded = true;
    notifyListeners();
  }

  void _seedStarterDecks() {
    for (final starter in starterDecks) {
      final deck = Deck(
        id: starter.id,
        title: starter.title,
        description: starter.description,
        createdAt: DateTime.now(),
      );
      _decks.add(deck);
      var index = 0;
      for (final (front, back) in starter.cards) {
        _cards.add(Flashcard(
          id: '${starter.id}-$index',
          deckId: starter.id,
          front: front,
          back: back,
          dueDay: _today,
        ));
        index += 1;
      }
    }
  }

  /// Returns null when nothing is stored yet, so a fresh install can be told
  /// apart from an install whose document got corrupted (which yields empty
  /// lists and must not resurrect the starter decks).
  static ({List<Deck> decks, List<Flashcard> cards, List<ReviewLog> log})? decode(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final parsed = jsonDecode(raw);
      if (parsed is! Map<String, dynamic>) return null;
      final decks = (parsed['decks'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(Deck.fromJson)
          .toList();
      final cards = (parsed['cards'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(Flashcard.fromJson)
          .toList();
      final log = (parsed['log'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(ReviewLog.fromJson)
          .toList();
      return (decks: decks, cards: cards, log: log);
    } catch (_) {
      return (decks: [], cards: [], log: []);
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      storageKey,
      jsonEncode({
        'decks': _decks.map((deck) => deck.toJson()).toList(),
        'cards': _cards.map((card) => card.toJson()).toList(),
        'log': _log.map((entry) => entry.toJson()).toList(),
      }),
    );
    notifyListeners();
  }

  Future<void> setDark(bool value) async {
    _dark = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('$storageKey.dark', value);
    notifyListeners();
  }

  Future<void> setNewPerDay(int value) async {
    _newPerDay = value.clamp(0, 100);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('$storageKey.newPerDay', _newPerDay);
    notifyListeners();
  }

  // ---- decks ----

  Future<Deck> addDeck(String title, {String description = ''}) async {
    final deck = Deck(
      id: 'deck-${DateTime.now().microsecondsSinceEpoch}',
      title: title.trim(),
      description: description.trim(),
      createdAt: DateTime.now(),
    );
    _decks.add(deck);
    await _save();
    return deck;
  }

  Future<void> deleteDeck(String deckId) async {
    _decks.removeWhere((deck) => deck.id == deckId);
    _cards.removeWhere((card) => card.deckId == deckId);
    await _save();
  }

  List<Flashcard> cardsOf(String deckId) => _cards.where((card) => card.deckId == deckId).toList();

  DeckProgress progressOf(Deck deck) {
    final cards = cardsOf(deck.id);
    final due = cards.where((card) => !card.isNew && card.dueDay <= _today).length;
    final fresh = cards.where((card) => card.isNew).length;
    final learned = cards.where((card) => !card.isNew).length;
    return DeckProgress(deck: deck, total: cards.length, due: due, fresh: fresh, learned: learned);
  }

  // ---- cards ----

  Future<Flashcard> addCard({
    required String deckId,
    required String front,
    required String back,
  }) async {
    final card = Flashcard(
      id: 'card-${DateTime.now().microsecondsSinceEpoch}',
      deckId: deckId,
      front: front.trim(),
      back: back.trim(),
      dueDay: _today,
    );
    _cards.add(card);
    await _save();
    return card;
  }

  Future<void> updateCard(Flashcard card) async {
    final index = _cards.indexWhere((existing) => existing.id == card.id);
    if (index == -1) return;
    _cards[index] = card;
    await _save();
  }

  Future<void> deleteCard(String cardId) async {
    _cards.removeWhere((card) => card.id == cardId);
    await _save();
  }

  /// Grades a card and records the review, which is what moves the streak and
  /// the daily counts.
  Future<Flashcard?> grade(String cardId, Grade grade, {DateTime? now}) async {
    final index = _cards.indexWhere((card) => card.id == cardId);
    if (index == -1) return null;
    final today = dayNumber(now ?? DateTime.now());
    final updated = _scheduler.apply(_cards[index], grade, today);
    _cards[index] = updated;
    _log.add(ReviewLog(cardId: cardId, day: today, grade: grade));
    await _save();
    return updated;
  }

  /// The cards to study today: everything due, plus new cards up to the daily
  /// limit. Passing [deckId] limits the queue to one deck.
  List<Flashcard> queue({String? deckId}) {
    final pool = deckId == null ? _cards : cardsOf(deckId);
    return studyQueue(pool, _today, newLimit: _newPerDay);
  }

  int dueToday({String? deckId}) {
    final pool = deckId == null ? _cards : cardsOf(deckId);
    return pool.where((card) => !card.isNew && card.dueDay <= _today).length;
  }

  int newToday({String? deckId}) {
    final pool = deckId == null ? _cards : cardsOf(deckId);
    final fresh = pool.where((card) => card.isNew).toList()
      ..sort((a, b) => a.dueDay.compareTo(b.dueDay));
    return fresh.length > _newPerDay ? _newPerDay : fresh.length;
  }

  int get streak => streakLength(_log.map((entry) => entry.day), _today);
  int get reviewsToday => _log.where((entry) => entry.day == _today).length;
  int get retention => retentionPercent(_log);
  int get totalReviews => _log.length;
  List<int> get lastSevenDays => reviewDaysWindow(_log, _today);

  /// Test and demo helper: replace everything without touching the device.
  @visibleForTesting
  void seed({
    List<Deck>? decks,
    List<Flashcard>? cards,
    List<ReviewLog>? log,
    bool dark = false,
    DateTime? today,
  }) {
    _decks
      ..clear()
      ..addAll(decks ?? []);
    _cards
      ..clear()
      ..addAll(cards ?? []);
    _log
      ..clear()
      ..addAll(log ?? []);
    _dark = dark;
    _today = dayNumber(today ?? DateTime.now());
    _loaded = true;
    notifyListeners();
  }
}
