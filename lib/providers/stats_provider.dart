import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'auth_provider.dart';
import 'service_provider.dart';

class UserStats {
  final int totalCardsStudied;
  final int totalQuizzesCompleted;
  final int dailyStreak;
  final double dailyStudyTime;
  final double averageQuizScore;
  final List<double> weeklyProgress; // 7 values for Mon-Sun
  final Map<String, double> subjectPerformance; // Category -> Average score %

  UserStats({
    required this.totalCardsStudied,
    required this.totalQuizzesCompleted,
    required this.dailyStreak,
    required this.dailyStudyTime,
    required this.averageQuizScore,
    required this.weeklyProgress,
    required this.subjectPerformance,
  });
}

final statsProvider = FutureProvider<UserStats>((ref) async {
  final user = ref.watch(authProvider).value;
  if (user == null) {
    return UserStats(
      totalCardsStudied: 0,
      totalQuizzesCompleted: 0,
      dailyStreak: 0,
      dailyStudyTime: 0.0,
      averageQuizScore: 0.0,
      weeklyProgress: List.filled(7, 0.0),
      subjectPerformance: {},
    );
  }

  final db = ref.read(databaseServiceProvider);
  final quizResults = await db.getQuizResults(user.uid);

  // Compute average score
  double totalPercentage = 0.0;
  for (var res in quizResults) {
    totalPercentage += res.percentage;
  }
  double averageScore = quizResults.isEmpty ? 0.0 : totalPercentage / quizResults.length;

  // Compute weekly progress (aggregate count of quizzes done in the last 7 days)
  List<double> weeklyProgress = List.filled(7, 0.0);
  final now = DateTime.now();
  for (var res in quizResults) {
    final difference = now.difference(res.date).inDays;
    if (difference < 7) {
      // Find weekday (0 = Monday, 6 = Sunday in our list)
      // res.date.weekday returns 1 for Monday, 7 for Sunday
      int index = res.date.weekday - 1;
      if (index >= 0 && index < 7) {
        weeklyProgress[index] += 1;
      }
    }
  }

  // Compute subject performance (category averages)
  Map<String, List<double>> catScores = {};
  for (var res in quizResults) {
    catScores.putIfAbsent(res.category, () => []).add(res.percentage);
  }

  Map<String, double> subjectPerformance = {};
  catScores.forEach((cat, scores) {
    double sum = scores.reduce((a, b) => a + b);
    subjectPerformance[cat] = sum / scores.length;
  });

  // Ensure default categories exist in performance for pie charts if empty
  final defaultCategories = ['Programming', 'Mathematics', 'Science', 'History', 'General Knowledge'];
  for (var cat in defaultCategories) {
    if (!subjectPerformance.containsKey(cat)) {
      subjectPerformance[cat] = 0.0;
    }
  }

  return UserStats(
    totalCardsStudied: user.totalCardsStudied,
    totalQuizzesCompleted: user.totalQuizzesCompleted,
    dailyStreak: user.dailyStreak,
    dailyStudyTime: user.dailyStudyTimeMinutes,
    averageQuizScore: averageScore,
    weeklyProgress: weeklyProgress,
    subjectPerformance: subjectPerformance,
  );
});
