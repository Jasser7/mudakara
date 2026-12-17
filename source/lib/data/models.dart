/// Data model for مذاكرة: decks, cards and the review log.
library;

/// How the user graded their recall. The order is the order of the buttons.
enum Grade { again, hard, good, easy }

extension GradeX on Grade {
  String get label => switch (this) {
        Grade.again => 'مش فاكر',
        Grade.hard => 'صعب',
        Grade.good => 'تمام',
        Grade.easy => 'سهل',
      };
}

class Deck {
  const Deck({required this.id, required this.title, required this.createdAt, this.description = ''});

  final String id;
  final String title;
  final String description;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'createdAt': createdAt.toIso8601String(),
      };

  static Deck fromJson(Map<String, dynamic> json) => Deck(
        id: json['id'] as String,
        title: json['title'] as String,
        description: json['description'] as String? ?? '',
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}

/// One flashcard with its scheduling state.
///
/// [dueDay] is a day number (see `dayNumber`) so "due today" is an integer
/// comparison and survives time zones and daylight saving changes.
class Flashcard {
  const Flashcard({
    required this.id,
    required this.deckId,
    required this.front,
    required this.back,
    this.ease = 2.5,
    this.intervalDays = 0,
    this.reps = 0,
    this.lapses = 0,
    required this.dueDay,
    this.lastReviewDay,
  });

  final String id;
  final String deckId;
  final String front;
  final String back;

  /// SM-2 style ease factor, clamped to 1.3 - 3.0.
  final double ease;
  final int intervalDays;
  final int reps;
  final int lapses;
  final int dueDay;
  final int? lastReviewDay;

  /// A card that has never been reviewed.
  bool get isNew => reps == 0;

  Flashcard copyWith({
    String? front,
    String? back,
    double? ease,
    int? intervalDays,
    int? reps,
    int? lapses,
    int? dueDay,
    int? lastReviewDay,
  }) =>
      Flashcard(
        id: id,
        deckId: deckId,
        front: front ?? this.front,
        back: back ?? this.back,
        ease: ease ?? this.ease,
        intervalDays: intervalDays ?? this.intervalDays,
        reps: reps ?? this.reps,
        lapses: lapses ?? this.lapses,
        dueDay: dueDay ?? this.dueDay,
        lastReviewDay: lastReviewDay ?? this.lastReviewDay,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'deckId': deckId,
        'front': front,
        'back': back,
        'ease': ease,
        'intervalDays': intervalDays,
        'reps': reps,
        'lapses': lapses,
        'dueDay': dueDay,
        'lastReviewDay': lastReviewDay,
      };

  static Flashcard fromJson(Map<String, dynamic> json) => Flashcard(
        id: json['id'] as String,
        deckId: json['deckId'] as String,
        front: json['front'] as String,
        back: json['back'] as String,
        ease: (json['ease'] as num?)?.toDouble() ?? 2.5,
        intervalDays: (json['intervalDays'] as num?)?.toInt() ?? 0,
        reps: (json['reps'] as num?)?.toInt() ?? 0,
        lapses: (json['lapses'] as num?)?.toInt() ?? 0,
        dueDay: (json['dueDay'] as num).toInt(),
        lastReviewDay: (json['lastReviewDay'] as num?)?.toInt(),
      );
}

/// One graded review, kept so streaks and daily counts can be computed.
class ReviewLog {
  const ReviewLog({required this.cardId, required this.day, required this.grade});

  final String cardId;
  final int day;
  final Grade grade;

  Map<String, dynamic> toJson() => {'cardId': cardId, 'day': day, 'grade': grade.name};

  static ReviewLog fromJson(Map<String, dynamic> json) => ReviewLog(
        cardId: json['cardId'] as String,
        day: (json['day'] as num).toInt(),
        grade: Grade.values.firstWhere((value) => value.name == json['grade'],
            orElse: () => Grade.good),
      );
}
