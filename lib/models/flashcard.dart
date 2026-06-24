enum CardDifficulty {
  easy,
  medium,
  hard;

  String toJson() => name;
  static CardDifficulty fromJson(String json) {
    return CardDifficulty.values.firstWhere(
      (e) => e.name == json,
      orElse: () => CardDifficulty.medium,
    );
  }
}

enum CardStatus {
  known,
  needRevision,
  none;

  String toJson() => name;
  static CardStatus fromJson(String json) {
    return CardStatus.values.firstWhere(
      (e) => e.name == json,
      orElse: () => CardStatus.none,
    );
  }
}

class Flashcard {
  final String id;
  final String question;
  final String answer;
  final String? imageUrl;
  final CardDifficulty difficulty;
  final CardStatus status;
  final bool isFavorite;

  Flashcard({
    required this.id,
    required this.question,
    required this.answer,
    this.imageUrl,
    this.difficulty = CardDifficulty.medium,
    this.status = CardStatus.none,
    this.isFavorite = false,
  });

  Flashcard copyWith({
    String? id,
    String? question,
    String? answer,
    String? imageUrl,
    CardDifficulty? difficulty,
    CardStatus? status,
    bool? isFavorite,
  }) {
    return Flashcard(
      id: id ?? this.id,
      question: question ?? this.question,
      answer: answer ?? this.answer,
      imageUrl: imageUrl ?? this.imageUrl,
      difficulty: difficulty ?? this.difficulty,
      status: status ?? this.status,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'question': question,
      'answer': answer,
      'imageUrl': imageUrl,
      'difficulty': difficulty.toJson(),
      'status': status.toJson(),
      'isFavorite': isFavorite,
    };
  }

  factory Flashcard.fromJson(Map<String, dynamic> json) {
    return Flashcard(
      id: json['id'] as String,
      question: json['question'] as String,
      answer: json['answer'] as String,
      imageUrl: json['imageUrl'] as String?,
      difficulty: CardDifficulty.fromJson(json['difficulty'] as String? ?? 'medium'),
      status: CardStatus.fromJson(json['status'] as String? ?? 'none'),
      isFavorite: json['isFavorite'] as bool? ?? false,
    );
  }
}
