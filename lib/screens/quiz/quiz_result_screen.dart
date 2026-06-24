import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/quiz_provider.dart';

class QuizResultScreen extends ConsumerWidget {
  const QuizResultScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(quizProvider);

    final total = state.questions.length;
    final percentage = total > 0 ? (state.correctCount / total) * 100 : 0.0;

    // Guard: if no quiz data, redirect back to quiz setup
    if (total == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.go('/quiz');
      });
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quiz Results'),
        centerTitle: true,
        automaticallyImplyLeading: false, // Hide back button
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              const Text(
                'Quiz Completed!',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              
              // Percentage
              Text(
                '${percentage.toStringAsFixed(0)}%',
                style: TextStyle(
                  fontSize: 56,
                  fontWeight: FontWeight.w900,
                  color: percentage >= 70 ? Colors.green : Colors.orange,
                ),
              ),
              const SizedBox(height: 16),

              // Correct / Wrong Counts
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildCountColumn(Icons.check_circle, Colors.green, '${state.correctCount} Correct'),
                  _buildCountColumn(Icons.cancel, Colors.redAccent, '${state.wrongCount} Wrong'),
                ],
              ),
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 8),
              const Text('Review Answers', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 16),

              // Scrollable list of answers
              Expanded(
                child: ListView.separated(
                  itemCount: state.questions.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final q = state.questions[index];
                    String correctAns = q.answer;
                    if (state.quizType == QuizType.trueFalse) {
                      correctAns = state.trueOrFalseCorrectAnswers[index] ? 'True' : 'False';
                    }

                    final userAnswer = index < state.userAnswers.length ? state.userAnswers[index] : '';
                    
                    bool isCorrect = false;
                    if (state.quizType == QuizType.fillInBlank) {
                      final clean = userAnswer.trim().toLowerCase();
                      final exp = correctAns.trim().toLowerCase();
                      isCorrect = clean == exp || (exp.contains(clean) && clean.length > 2);
                    } else {
                      isCorrect = userAnswer.trim().toLowerCase() == correctAns.trim().toLowerCase();
                    }

                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isCorrect ? Colors.green.withOpacity(0.1) : Colors.redAccent.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isCorrect ? Colors.green.withOpacity(0.3) : Colors.redAccent.withOpacity(0.3),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Q${index + 1}: ${q.question}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          const SizedBox(height: 8),
                          Text('Your answer: ${userAnswer.isEmpty ? "Skipped" : userAnswer}', 
                              style: TextStyle(color: isCorrect ? Colors.green.shade700 : Colors.red.shade700, fontWeight: FontWeight.w600)),
                          if (!isCorrect)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text('Correct answer: $correctAns', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.w600)),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),

              // Actions
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        context.go('/home');
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Home', style: TextStyle(fontSize: 16)),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        context.go('/quiz');
                      },
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Play Again', style: TextStyle(fontSize: 16)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCountColumn(IconData icon, Color color, String label) {
    return Column(
      children: [
        Icon(icon, color: color, size: 40),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      ],
    );
  }
}
