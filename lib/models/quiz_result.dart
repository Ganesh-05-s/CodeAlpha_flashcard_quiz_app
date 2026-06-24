class QuizResult {
  final String id;
  final String category;
  final int correctAnswers;
  final int wrongAnswers;
  final double percentage;
  final int timeTakenInSeconds;
  final DateTime date;

  QuizResult({
    required this.id,
    required this.category,
    required this.correctAnswers,
    required this.wrongAnswers,
    required this.percentage,
    required this.timeTakenInSeconds,
    required this.date,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'category': category,
      'correctAnswers': correctAnswers,
      'wrongAnswers': wrongAnswers,
      'percentage': percentage,
      'timeTakenInSeconds': timeTakenInSeconds,
      'date': date.toIso8601String(),
    };
  }

  factory QuizResult.fromJson(Map<String, dynamic> json) {
    return QuizResult(
      id: json['id'] as String,
      category: json['category'] as String? ?? 'General Knowledge',
      correctAnswers: json['correctAnswers'] as int? ?? 0,
      wrongAnswers: json['wrongAnswers'] as int? ?? 0,
      percentage: (json['percentage'] as num? ?? 0.0).toDouble(),
      timeTakenInSeconds: json['timeTakenInSeconds'] as int? ?? 0,
      date: DateTime.tryParse(json['date'] as String) ?? DateTime.now(),
    );
  }
}
