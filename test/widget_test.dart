import 'package:flutter_test/flutter_test.dart';
import 'package:flash_master/models/flashcard.dart';

void main() {
  group('Flashcard Model Tests', () {
    test('Flashcard should serialize and deserialize correctly', () {
      final card = Flashcard(
        id: 'test-123',
        question: 'What is Dart?',
        answer: 'A client-optimized programming language for fast apps on any platform.',
        difficulty: CardDifficulty.easy,
        status: CardStatus.known,
        isFavorite: true,
      );

      final json = card.toJson();
      expect(json['id'], 'test-123');
      expect(json['question'], 'What is Dart?');
      expect(json['difficulty'], 'easy');
      expect(json['status'], 'known');
      expect(json['isFavorite'], true);

      final parsed = Flashcard.fromJson(json);
      expect(parsed.id, card.id);
      expect(parsed.question, card.question);
      expect(parsed.answer, card.answer);
      expect(parsed.difficulty, card.difficulty);
      expect(parsed.status, card.status);
      expect(parsed.isFavorite, card.isFavorite);
    });
  });
}
