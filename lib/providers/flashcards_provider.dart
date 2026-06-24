import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:uuid/uuid.dart';
import '../models/flashcard.dart';
import '../models/flashcard_set.dart';
import 'auth_provider.dart';
import 'service_provider.dart';

class FlashcardSetsNotifier
    extends AsyncNotifier<List<FlashcardSet>> {
  final Uuid _uuid = const Uuid();

  @override
  Future<List<FlashcardSet>> build() async {
    final user = ref.watch(authProvider).value;
    if (user == null) return [];

    final db = ref.read(databaseServiceProvider);
    return db.getFlashcardSets(user.uid);
  }

  Future<void> createSet(
      String name, String description, String category) async {
    final user = ref.read(authProvider).value;
    if (user == null) return;

    final db = ref.read(databaseServiceProvider);
    final newSet = FlashcardSet(
      id: _uuid.v4(),
      name: name,
      description: description,
      category: category,
      cards: [],
    );

    final currentSets = state.value ?? [];
    state = AsyncValue.data([...currentSets, newSet]);

    try {
      await db.saveFlashcardSet(user.uid, newSet);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> updateSet(String setId, String name, String description,
      String category) async {
    final user = ref.read(authProvider).value;
    if (user == null) return;

    final db = ref.read(databaseServiceProvider);
    final currentSets = state.value ?? [];
    final index = currentSets.indexWhere((s) => s.id == setId);
    if (index == -1) return;

    final updatedSet = currentSets[index].copyWith(
      name: name,
      description: description,
      category: category,
    );

    var updatedList = List<FlashcardSet>.from(currentSets);
    updatedList[index] = updatedSet;
    state = AsyncValue.data(updatedList);

    try {
      await db.saveFlashcardSet(user.uid, updatedSet);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> deleteSet(String setId) async {
    final user = ref.read(authProvider).value;
    if (user == null) return;

    final db = ref.read(databaseServiceProvider);
    final currentSets = state.value ?? [];
    state = AsyncValue.data(
        currentSets.where((s) => s.id != setId).toList());

    try {
      await db.deleteFlashcardSet(user.uid, setId);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> addCard(String setId, String question, String answer,
      CardDifficulty difficulty, String? imageUrl) async {
    final user = ref.read(authProvider).value;
    if (user == null) return;

    final db = ref.read(databaseServiceProvider);
    final currentSets = state.value ?? [];
    final index = currentSets.indexWhere((s) => s.id == setId);
    if (index == -1) return;

    final newCard = Flashcard(
      id: _uuid.v4(),
      question: question,
      answer: answer,
      difficulty: difficulty,
      imageUrl: imageUrl,
    );

    final updatedSet = currentSets[index].copyWith(
      cards: [...currentSets[index].cards, newCard],
    );

    var updatedList = List<FlashcardSet>.from(currentSets);
    updatedList[index] = updatedSet;
    state = AsyncValue.data(updatedList);

    try {
      await db.saveFlashcardSet(user.uid, updatedSet);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> updateCard(
      String setId,
      String cardId,
      String question,
      String answer,
      CardDifficulty difficulty,
      String? imageUrl) async {
    final user = ref.read(authProvider).value;
    if (user == null) return;

    final db = ref.read(databaseServiceProvider);
    final currentSets = state.value ?? [];
    final setIndex = currentSets.indexWhere((s) => s.id == setId);
    if (setIndex == -1) return;

    final cardIndex =
        currentSets[setIndex].cards.indexWhere((c) => c.id == cardId);
    if (cardIndex == -1) return;

    final updatedCard = currentSets[setIndex].cards[cardIndex].copyWith(
      question: question,
      answer: answer,
      difficulty: difficulty,
      imageUrl: imageUrl,
    );

    var updatedCards = List<Flashcard>.from(currentSets[setIndex].cards);
    updatedCards[cardIndex] = updatedCard;

    final updatedSet = currentSets[setIndex].copyWith(cards: updatedCards);

    var updatedList = List<FlashcardSet>.from(currentSets);
    updatedList[setIndex] = updatedSet;
    state = AsyncValue.data(updatedList);

    try {
      await db.saveFlashcardSet(user.uid, updatedSet);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> deleteCard(String setId, String cardId) async {
    final user = ref.read(authProvider).value;
    if (user == null) return;

    final db = ref.read(databaseServiceProvider);
    final currentSets = state.value ?? [];
    final setIndex = currentSets.indexWhere((s) => s.id == setId);
    if (setIndex == -1) return;

    final updatedCards = currentSets[setIndex]
        .cards
        .where((c) => c.id != cardId)
        .toList();
    final updatedSet = currentSets[setIndex].copyWith(cards: updatedCards);

    var updatedList = List<FlashcardSet>.from(currentSets);
    updatedList[setIndex] = updatedSet;
    state = AsyncValue.data(updatedList);

    try {
      await db.saveFlashcardSet(user.uid, updatedSet);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> updateCardStatus(
      String setId, String cardId, CardStatus status) async {
    final user = ref.read(authProvider).value;
    if (user == null) return;

    final db = ref.read(databaseServiceProvider);
    final currentSets = state.value ?? [];
    final setIndex = currentSets.indexWhere((s) => s.id == setId);
    if (setIndex == -1) return;

    final cardIndex =
        currentSets[setIndex].cards.indexWhere((c) => c.id == cardId);
    if (cardIndex == -1) return;

    final updatedCard =
        currentSets[setIndex].cards[cardIndex].copyWith(status: status);
    var updatedCards = List<Flashcard>.from(currentSets[setIndex].cards);
    updatedCards[cardIndex] = updatedCard;

    final updatedSet = currentSets[setIndex].copyWith(cards: updatedCards);
    var updatedList = List<FlashcardSet>.from(currentSets);
    updatedList[setIndex] = updatedSet;
    state = AsyncValue.data(updatedList);

    try {
      await db.saveFlashcardSet(user.uid, updatedSet);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> toggleCardFavorite(String setId, String cardId) async {
    final user = ref.read(authProvider).value;
    if (user == null) return;

    final db = ref.read(databaseServiceProvider);
    final currentSets = state.value ?? [];
    final setIndex = currentSets.indexWhere((s) => s.id == setId);
    if (setIndex == -1) return;

    final cardIndex =
        currentSets[setIndex].cards.indexWhere((c) => c.id == cardId);
    if (cardIndex == -1) return;

    final card = currentSets[setIndex].cards[cardIndex];
    final updatedCard = card.copyWith(isFavorite: !card.isFavorite);
    var updatedCards = List<Flashcard>.from(currentSets[setIndex].cards);
    updatedCards[cardIndex] = updatedCard;

    final updatedSet = currentSets[setIndex].copyWith(cards: updatedCards);
    var updatedList = List<FlashcardSet>.from(currentSets);
    updatedList[setIndex] = updatedSet;
    state = AsyncValue.data(updatedList);

    try {
      await db.saveFlashcardSet(user.uid, updatedSet);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  String exportToJSON() {
    final sets = state.value ?? [];
    final list = sets.map((s) => s.toJson()).toList();
    return const JsonEncoder.withIndent('  ').convert(list);
  }

  Future<void> importFromJSON(String jsonStr) async {
    final user = ref.read(authProvider).value;
    if (user == null) return;

    try {
      final decoded = json.decode(jsonStr);
      if (decoded is! List) {
        throw const FormatException(
            'Import content must be a JSON array of flashcard sets.');
      }

      final db = ref.read(databaseServiceProvider);
      final List<FlashcardSet> importedSets = [];
      for (var item in decoded) {
        if (item is Map<String, dynamic>) {
          final originalSet = FlashcardSet.fromJson(item);
          final newCards =
              originalSet.cards.map((c) => c.copyWith(id: _uuid.v4())).toList();
          final newSet = originalSet.copyWith(
            id: _uuid.v4(),
            cards: newCards,
          );
          importedSets.add(newSet);
          await db.saveFlashcardSet(user.uid, newSet);
        }
      }

      final currentSets = state.value ?? [];
      state = AsyncValue.data([...currentSets, ...importedSets]);
    } catch (e) {
      rethrow;
    }
  }
}

final flashcardSetsProvider =
    AsyncNotifierProvider<FlashcardSetsNotifier, List<FlashcardSet>>(() {
  return FlashcardSetsNotifier();
});

// Filters and Searches
final categoryFilterProvider = StateProvider<String>((ref) => 'All');
final searchQueryProvider = StateProvider<String>((ref) => '');

final filteredFlashcardSetsProvider = Provider<List<FlashcardSet>>((ref) {
  final setsAsync = ref.watch(flashcardSetsProvider);
  final category = ref.watch(categoryFilterProvider);
  final query = ref.watch(searchQueryProvider).toLowerCase();

  return setsAsync.maybeWhen(
    data: (sets) {
      return sets.where((set) {
        final matchesCategory = category == 'All' || set.category == category;
        final matchesSearch = set.name.toLowerCase().contains(query) ||
            set.description.toLowerCase().contains(query);
        return matchesCategory && matchesSearch;
      }).toList();
    },
    orElse: () => [],
  );
});
