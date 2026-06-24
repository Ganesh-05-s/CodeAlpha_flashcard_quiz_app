import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/quiz_provider.dart';

class QuizPlayScreen extends ConsumerStatefulWidget {
  final String setId;
  final String typeString;

  const QuizPlayScreen({
    super.key,
    required this.setId,
    required this.typeString,
  });

  @override
  ConsumerState<QuizPlayScreen> createState() => _QuizPlayScreenState();
}

class _QuizPlayScreenState extends ConsumerState<QuizPlayScreen> {
  final _blankController = TextEditingController();

  @override
  void dispose() {
    _blankController.dispose();
    super.dispose();
  }

  void _submitBlankAnswer() {
    final text = _blankController.text.trim();
    if (text.isNotEmpty) {
      ref.read(quizProvider.notifier).submitAnswer(text);
      _blankController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final quizState = ref.watch(quizProvider);

    // Listen for quiz completion to navigate to the result screen
    ref.listen<QuizState>(quizProvider, (previous, next) {
      if ((previous == null || !previous.isCompleted) && next.isCompleted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            context.go('/quiz/result');
          }
        });
      }
    });

    if (quizState.questions.isEmpty) {
      return const Scaffold(body: Center(child: Text('Loading Quiz...')));
    }

    if (quizState.isCompleted) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    final currentCard = quizState.questions[quizState.currentIndex];
    final totalQuestions = quizState.questions.length;
    final timePercent = quizState.totalDurationSeconds > 0
        ? quizState.timeLeft / quizState.totalDurationSeconds
        : 0.0;

    // Decide timer color based on time remaining
    Color timerColor = Colors.green;
    if (quizState.timeLeft <= 3) {
      timerColor = Colors.redAccent;
    } else if (quizState.timeLeft <= 7) {
      timerColor = Colors.orangeAccent;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Quiz: ${quizState.activeSet?.name ?? "Play"}'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () {
            showDialog(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Exit Quiz'),
                content: const Text('Are you sure you want to exit the quiz? Your current progress will be lost.'),
                actions: [
                  TextButton(
                    onPressed: () => context.pop(),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      context.pop(); // Close dialog
                      context.go('/home'); // Exit to home
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                    child: const Text('Exit', style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            );
          },
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Progress and Info Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Question ${quizState.currentIndex + 1} of $totalQuestions',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: theme.primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      quizState.quizType.displayName,
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.primaryColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Timer Bar
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: timePercent,
                  minHeight: 10,
                  backgroundColor: theme.colorScheme.onSurface.withOpacity(0.05),
                  valueColor: AlwaysStoppedAnimation<Color>(timerColor),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  '${quizState.timeLeft}s remaining',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: timerColor,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Question Card
              Expanded(
                flex: 3,
                child: Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: theme.brightness == Brightness.dark
                            ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
                            : [Colors.white, Colors.grey.shade50],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: SingleChildScrollView(
                        child: Text(
                          currentCard.question,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            height: 1.4,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // Answers Input Section
              Expanded(
                flex: 4,
                child: _buildAnswerOptions(theme, quizState, currentCard),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnswerOptions(ThemeData theme, QuizState state, dynamic currentCard) {
    if (state.quizType == QuizType.mcq) {
      final options = state.optionsList[state.currentIndex];
      return ListView.separated(
        shrinkWrap: true,
        physics: const BouncingScrollPhysics(),
        itemCount: options.length,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final option = options[index];
          return ElevatedButton(
            onPressed: () => ref.read(quizProvider.notifier).submitAnswer(option),
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.brightness == Brightness.dark
                  ? const Color(0xFF1E293B)
                  : Colors.white,
              foregroundColor: theme.colorScheme.onSurface,
              elevation: 1,
              side: BorderSide(color: theme.colorScheme.primary.withOpacity(0.1)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            ),
            child: Text(
              option,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
          );
        },
      );
    } else if (state.quizType == QuizType.trueFalse) {
      final statement = state.statements[state.currentIndex];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            color: theme.colorScheme.primary.withOpacity(0.05),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: theme.colorScheme.primary.withOpacity(0.1)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Proposed Answer: "$statement"',
                style: const TextStyle(fontSize: 16, fontStyle: FontStyle.italic),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 60,
                  child: ElevatedButton.icon(
                    onPressed: () => ref.read(quizProvider.notifier).submitAnswer('true'),
                    icon: const Icon(Icons.check, color: Colors.white),
                    label: const Text('TRUE', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: SizedBox(
                  height: 60,
                  child: ElevatedButton.icon(
                    onPressed: () => ref.read(quizProvider.notifier).submitAnswer('false'),
                    icon: const Icon(Icons.close, color: Colors.white),
                    label: const Text('FALSE', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
        ],
      );
    } else {
      // Fill in the Blanks input panel
      return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _blankController,
              decoration: const InputDecoration(
                labelText: 'Your Answer',
                hintText: 'Type answer here...',
                prefixIcon: Icon(Icons.edit_note),
              ),
              maxLines: 1,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submitBlankAnswer(),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: _submitBlankAnswer,
                child: const Text('Submit Answer'),
              ),
            ),
          ],
        ),
      );
    }
  }
}
