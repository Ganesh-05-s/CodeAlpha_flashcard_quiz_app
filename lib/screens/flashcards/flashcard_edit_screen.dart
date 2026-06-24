import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../models/flashcard.dart';
import '../../providers/flashcards_provider.dart';

class FlashcardEditScreen extends ConsumerStatefulWidget {
  final String setId;

  const FlashcardEditScreen({
    super.key,
    required this.setId,
  });

  @override
  ConsumerState<FlashcardEditScreen> createState() => _FlashcardEditScreenState();
}

class _FlashcardEditScreenState extends ConsumerState<FlashcardEditScreen> {
  final _setFormKey = GlobalKey<FormState>();
  late TextEditingController _setNameController;
  late TextEditingController _setDescriptionController;
  late String _selectedCategory;

  @override
  void initState() {
    super.initState();
    _setNameController = TextEditingController();
    _setDescriptionController = TextEditingController();
    _selectedCategory = 'Programming';
  }

  @override
  void dispose() {
    _setNameController.dispose();
    _setDescriptionController.dispose();
    super.dispose();
  }

  void _showAddEditCardDialog({Flashcard? existingCard}) {
    final questionController = TextEditingController(text: existingCard?.question ?? '');
    final answerController = TextEditingController(text: existingCard?.answer ?? '');
    CardDifficulty selectedDifficulty = existingCard?.difficulty ?? CardDifficulty.medium;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text(existingCard == null ? 'Add Flashcard' : 'Edit Flashcard'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: questionController,
                      decoration: const InputDecoration(
                        labelText: 'Question',
                        hintText: 'e.g., What is 2 + 2?',
                      ),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: answerController,
                      decoration: const InputDecoration(
                        labelText: 'Answer',
                        hintText: 'e.g., 4',
                      ),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<CardDifficulty>(
                      value: selectedDifficulty,
                      decoration: const InputDecoration(labelText: 'Difficulty'),
                      items: CardDifficulty.values.map((diff) {
                        return DropdownMenuItem(
                          value: diff,
                          child: Text(diff.name.toUpperCase()),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => selectedDifficulty = val);
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => context.pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final q = questionController.text.trim();
                    final a = answerController.text.trim();
                    if (q.isNotEmpty && a.isNotEmpty) {
                      final notifier = ref.read(flashcardSetsProvider.notifier);
                      if (existingCard == null) {
                        notifier.addCard(widget.setId, q, a, selectedDifficulty, null);
                      } else {
                        notifier.updateCard(widget.setId, existingCard.id, q, a, selectedDifficulty, null);
                      }
                      context.pop();
                    }
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _saveSetDetails() {
    if (!_setFormKey.currentState!.validate()) return;
    
    ref.read(flashcardSetsProvider.notifier).updateSet(
          widget.setId,
          _setNameController.text.trim(),
          _setDescriptionController.text.trim(),
          _selectedCategory,
        );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Flashcard set updated successfully!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final setsAsync = ref.watch(flashcardSetsProvider);

    return setsAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (err, stack) => Scaffold(body: Center(child: Text('Error: $err'))),
      data: (sets) {
        final currentSetIndex = sets.indexWhere((s) => s.id == widget.setId);
        if (currentSetIndex == -1) {
          return const Scaffold(body: Center(child: Text('Flashcard set not found.')));
        }

        final activeSet = sets[currentSetIndex];

        // Seed details controllers if empty
        if (_setNameController.text.isEmpty && _setDescriptionController.text.isEmpty) {
          _setNameController.text = activeSet.name;
          _setDescriptionController.text = activeSet.description;
          _selectedCategory = activeSet.category;
        }

        final categories = ['Programming', 'Mathematics', 'Science', 'History', 'General Knowledge'];

        return Scaffold(
          appBar: AppBar(
            title: const Text('Edit Set & Cards'),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => context.go('/flashcards'),
            ),
          ),
          body: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Set metadata details form
                Card(
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Form(
                      key: _setFormKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Set Details',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _setNameController,
                            decoration: const InputDecoration(labelText: 'Set Name'),
                            validator: (v) => v == null || v.isEmpty ? 'Set name cannot be empty' : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _setDescriptionController,
                            decoration: const InputDecoration(labelText: 'Description'),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            value: _selectedCategory,
                            decoration: const InputDecoration(labelText: 'Category'),
                            items: categories.map((cat) {
                              return DropdownMenuItem(value: cat, child: Text(cat));
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _selectedCategory = val);
                              }
                            },
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _saveSetDetails,
                              icon: const Icon(Icons.save),
                              label: const Text('Update Set Details'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Cards listing section
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Cards (${activeSet.cards.length})',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    ElevatedButton.icon(
                      onPressed: () => _showAddEditCardDialog(),
                      icon: const Icon(Icons.add),
                      label: const Text('Add Card'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                if (activeSet.cards.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Column(
                        children: [
                          Icon(Icons.style_outlined, size: 64, color: Colors.grey.shade400),
                          const SizedBox(height: 12),
                          Text('No cards in this set yet. Add some!', style: TextStyle(color: Colors.grey.shade500)),
                        ],
                      ),
                    ),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: activeSet.cards.length,
                    itemBuilder: (context, index) {
                      final card = activeSet.cards[index];
                      Color diffColor;
                      switch (card.difficulty) {
                        case CardDifficulty.easy:
                          diffColor = Colors.green;
                          break;
                        case CardDifficulty.medium:
                          diffColor = Colors.orange;
                          break;
                        case CardDifficulty.hard:
                          diffColor = Colors.redAccent;
                          break;
                      }

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          title: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: diffColor.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  card.difficulty.name.toUpperCase(),
                                  style: TextStyle(fontSize: 10, color: diffColor, fontWeight: FontWeight.bold),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  card.question,
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              card.answer,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit, color: Colors.orange),
                                onPressed: () => _showAddEditCardDialog(existingCard: card),
                                tooltip: 'Edit Card',
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete, color: Colors.redAccent),
                                onPressed: () {
                                  ref.read(flashcardSetsProvider.notifier).deleteCard(widget.setId, card.id);
                                },
                                tooltip: 'Delete Card',
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
