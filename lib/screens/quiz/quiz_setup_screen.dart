import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../models/flashcard_set.dart';
import '../../providers/flashcards_provider.dart';
import '../../providers/quiz_provider.dart';
import '../../widgets/gradient_background.dart';

class QuizSetupScreen extends ConsumerStatefulWidget {
  const QuizSetupScreen({super.key});

  @override
  ConsumerState<QuizSetupScreen> createState() => _QuizSetupScreenState();
}

class _QuizSetupScreenState extends ConsumerState<QuizSetupScreen> {
  FlashcardSet? _selectedSet;
  QuizType _selectedType = QuizType.mcq;
  int _timeLimitSeconds = 15;
  bool _randomize = true;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final setsAsync = ref.watch(flashcardSetsProvider);

    return GradientBackground(
      appBar: AppBar(
        title: const Text(
          'Quiz Setup',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: theme.scaffoldBackgroundColor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(32),
                  topRight: Radius.circular(32),
                ),
              ),
              child: setsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, stack) => Center(child: Text('Error: $err')),
                data: (sets) {
                  // Pre-select first set if none selected
                  if (_selectedSet == null && sets.isNotEmpty) {
                    _selectedSet = sets.first;
                  }

                  if (sets.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.assignment_outlined, size: 72, color: Colors.grey.shade400),
                            const SizedBox(height: 16),
                            const Text(
                              'Create a flashcard set with cards before starting a quiz!',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: () => context.go('/flashcards'),
                              child: const Text('Manage Flashcards'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Configure Your Challenge',
                          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 24),

                        // Dropdown to choose flashcard set
                        DropdownButtonFormField<FlashcardSet>(
                          value: _selectedSet,
                          decoration: const InputDecoration(
                            labelText: 'Select Flashcard Set',
                            prefixIcon: Icon(Icons.collections),
                          ),
                          items: sets.map((set) {
                            return DropdownMenuItem(
                              value: set,
                              child: Text('${set.name} (${set.cards.length} cards)'),
                            );
                          }).toList(),
                          onChanged: (val) {
                            setState(() {
                              _selectedSet = val;
                            });
                          },
                        ),
                        const SizedBox(height: 20),

                        // Dropdown to choose quiz type
                        DropdownButtonFormField<QuizType>(
                          value: _selectedType,
                          decoration: const InputDecoration(
                            labelText: 'Quiz Type',
                            prefixIcon: Icon(Icons.quiz),
                          ),
                          items: QuizType.values.map((type) {
                            return DropdownMenuItem(
                              value: type,
                              child: Text(type.displayName),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() {
                                _selectedType = val;
                              });
                            }
                          },
                        ),
                        const SizedBox(height: 20),

                        // Dropdown to choose timer limit per question
                        DropdownButtonFormField<int>(
                          value: _timeLimitSeconds,
                          decoration: const InputDecoration(
                            labelText: 'Time Limit per Question',
                            prefixIcon: Icon(Icons.timer),
                          ),
                          items: const [
                            DropdownMenuItem(value: 10, child: Text('10 seconds')),
                            DropdownMenuItem(value: 15, child: Text('15 seconds')),
                            DropdownMenuItem(value: 30, child: Text('30 seconds')),
                            DropdownMenuItem(value: 60, child: Text('60 seconds')),
                          ],
                          onChanged: (val) {
                            if (val != null) {
                              setState(() {
                                _timeLimitSeconds = val;
                              });
                            }
                          },
                        ),
                        const SizedBox(height: 24),

                        // Randomize Switch
                        Card(
                          elevation: 1,
                          child: SwitchListTile(
                            title: const Text('Randomize Questions'),
                            subtitle: const Text('Shuffle the cards for a harder challenge'),
                            secondary: const Icon(Icons.shuffle),
                            value: _randomize,
                            onChanged: (val) {
                              setState(() {
                                _randomize = val;
                              });
                            },
                          ),
                        ),
                        const SizedBox(height: 40),

                        // Launch button
                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: ElevatedButton(
                            onPressed: () {
                              if (_selectedSet != null && _selectedSet!.cards.isNotEmpty) {
                                // Initialize quiz session
                                ref.read(quizProvider.notifier).startQuiz(
                                      _selectedSet!,
                                      _selectedType,
                                      timeLimitSeconds: _timeLimitSeconds,
                                      randomize: _randomize,
                                    );
                                // Navigate to playing route
                                context.go('/quiz/play/${_selectedSet!.id}/${_selectedType.name}');
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Selected set has no cards to quiz on.'),
                                    backgroundColor: Colors.redAccent,
                                  ),
                                );
                              }
                            },
                            child: const Text('Start Quiz Challenge'),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
