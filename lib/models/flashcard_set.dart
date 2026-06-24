import 'flashcard.dart';

class FlashcardSet {
  final String id;
  final String name;
  final String description;
  final String category; // Programming, Mathematics, Science, History, General Knowledge
  final List<Flashcard> cards;

  FlashcardSet({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.cards,
  });

  FlashcardSet copyWith({
    String? id,
    String? name,
    String? description,
    String? category,
    List<Flashcard>? cards,
  }) {
    return FlashcardSet(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      category: category ?? this.category,
      cards: cards ?? this.cards,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'category': category,
      'cards': cards.map((c) => c.toJson()).toList(),
    };
  }

  factory FlashcardSet.fromJson(Map<String, dynamic> json) {
    var cardsList = (json['cards'] as List? ?? [])
        .map((c) => Flashcard.fromJson(c as Map<String, dynamic>))
        .toList();
    return FlashcardSet(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      category: json['category'] as String? ?? 'General Knowledge',
      cards: cardsList,
    );
  }
}
