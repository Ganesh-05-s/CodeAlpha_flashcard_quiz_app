import 'dart:async';
import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../models/flashcard.dart';
import '../models/flashcard_set.dart';
import '../models/quiz_result.dart';
import 'auth_provider.dart';
import 'service_provider.dart';

enum QuizType {
  mcq,
  trueFalse,
  fillInBlank;

  String get displayName {
    switch (this) {
      case QuizType.mcq:
        return 'Multiple Choice';
      case QuizType.trueFalse:
        return 'True / False';
      case QuizType.fillInBlank:
        return 'Fill in the Blanks';
    }
  }
}

class QuizState {
  final List<Flashcard> questions;
  final List<List<String>> optionsList;
  final List<bool> trueOrFalseCorrectAnswers;
  final List<String> statements;
  final int currentIndex;
  final int correctCount;
  final int wrongCount;
  final int timeLeft;
  final int totalDurationSeconds;
  final bool isCompleted;
  final List<String> userAnswers;
  final QuizType quizType;
  final FlashcardSet? activeSet;

  QuizState({
    this.questions = const [],
    this.optionsList = const [],
    this.trueOrFalseCorrectAnswers = const [],
    this.statements = const [],
    this.currentIndex = 0,
    this.correctCount = 0,
    this.wrongCount = 0,
    this.timeLeft = 0,
    this.totalDurationSeconds = 0,
    this.isCompleted = false,
    this.userAnswers = const [],
    this.quizType = QuizType.mcq,
    this.activeSet,
  });

  QuizState copyWith({
    List<Flashcard>? questions,
    List<List<String>>? optionsList,
    List<bool>? trueOrFalseCorrectAnswers,
    List<String>? statements,
    int? currentIndex,
    int? correctCount,
    int? wrongCount,
    int? timeLeft,
    int? totalDurationSeconds,
    bool? isCompleted,
    List<String>? userAnswers,
    QuizType? quizType,
    FlashcardSet? activeSet,
  }) {
    return QuizState(
      questions: questions ?? this.questions,
      optionsList: optionsList ?? this.optionsList,
      trueOrFalseCorrectAnswers:
          trueOrFalseCorrectAnswers ?? this.trueOrFalseCorrectAnswers,
      statements: statements ?? this.statements,
      currentIndex: currentIndex ?? this.currentIndex,
      correctCount: correctCount ?? this.correctCount,
      wrongCount: wrongCount ?? this.wrongCount,
      timeLeft: timeLeft ?? this.timeLeft,
      totalDurationSeconds: totalDurationSeconds ?? this.totalDurationSeconds,
      isCompleted: isCompleted ?? this.isCompleted,
      userAnswers: userAnswers ?? this.userAnswers,
      quizType: quizType ?? this.quizType,
      activeSet: activeSet ?? this.activeSet,
    );
  }
}

class QuizNotifier extends Notifier<QuizState> {
  Timer? _timer;
  final Random _random = Random();
  final Uuid _uuid = const Uuid();

  @override
  QuizState build() => QuizState();

  void startQuiz(FlashcardSet set, QuizType type,
      {int timeLimitSeconds = 15, bool randomize = true}) {
    _timer?.cancel();
    if (set.cards.isEmpty) return;

    List<Flashcard> questions = List.from(set.cards);
    if (randomize) {
      questions.shuffle(_random);
    }

    List<List<String>> optionsList = [];
    List<bool> tfAnswers = [];
    List<String> tfStatements = [];

    if (type == QuizType.mcq) {
      for (var q in questions) {
        List<String> options = [q.answer];
        List<String> distractors = set.cards
            .where((c) => c.answer != q.answer)
            .map((c) => c.answer)
            .toList();
        distractors.shuffle(_random);

        int numDistractors = min(3, distractors.length);
        options.addAll(distractors.take(numDistractors));

        while (options.length < min(4, set.cards.length)) {
          options.add('Option ${options.length + 1}');
        }

        options.shuffle(_random);
        optionsList.add(options);
      }
    } else if (type == QuizType.trueFalse) {
      for (var q in questions) {
        bool shouldBeTrue = _random.nextBool();
        tfAnswers.add(shouldBeTrue);

        if (shouldBeTrue) {
          tfStatements.add(q.answer);
        } else {
          final wrongCard = set.cards.firstWhere(
            (c) => c.answer != q.answer,
            orElse: () => q,
          );
          tfStatements.add(wrongCard.answer);
        }
      }
    }

    state = QuizState(
      questions: questions,
      optionsList: optionsList,
      trueOrFalseCorrectAnswers: tfAnswers,
      statements: tfStatements,
      currentIndex: 0,
      correctCount: 0,
      wrongCount: 0,
      timeLeft: timeLimitSeconds,
      totalDurationSeconds: timeLimitSeconds,
      isCompleted: false,
      userAnswers: [],
      quizType: type,
      activeSet: set,
    );

    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (state.timeLeft > 1) {
        state = state.copyWith(timeLeft: state.timeLeft - 1);
      } else {
        submitAnswer('');
      }
    });
  }

  void submitAnswer(String answer) {
    if (state.isCompleted) return;

    final isCorrect = _checkAnswer(answer);
    final nextAnswers = [...state.userAnswers, answer];

    int correct = state.correctCount + (isCorrect ? 1 : 0);
    int wrong = state.wrongCount + (isCorrect ? 0 : 1);

    if (state.currentIndex < state.questions.length - 1) {
      state = state.copyWith(
        currentIndex: state.currentIndex + 1,
        correctCount: correct,
        wrongCount: wrong,
        userAnswers: nextAnswers,
        timeLeft: state.totalDurationSeconds,
      );
      _startTimer();
    } else {
      _timer?.cancel();
      state = state.copyWith(
        correctCount: correct,
        wrongCount: wrong,
        userAnswers: nextAnswers,
        isCompleted: true,
      );
      _saveResults();
    }
  }

  bool _checkAnswer(String answer) {
    if (state.currentIndex >= state.questions.length) return false;
    final currentQuestion = state.questions[state.currentIndex];

    if (state.quizType == QuizType.mcq) {
      return answer == currentQuestion.answer;
    } else if (state.quizType == QuizType.trueFalse) {
      bool isStatementTrue =
          state.trueOrFalseCorrectAnswers[state.currentIndex];
      String expected = isStatementTrue ? 'true' : 'false';
      return answer.toLowerCase() == expected;
    } else {
      final cleanAnswer = answer.trim().toLowerCase();
      final cleanExpected = currentQuestion.answer.trim().toLowerCase();
      return cleanAnswer == cleanExpected ||
          cleanExpected.contains(cleanAnswer) && cleanAnswer.length > 2;
    }
  }

  Future<void> _saveResults() async {
    final user = ref.read(authProvider).value;
    if (user == null || state.activeSet == null) return;

    final db = ref.read(databaseServiceProvider);
    final double percentage =
        (state.correctCount / state.questions.length) * 100;

    final result = QuizResult(
      id: _uuid.v4(),
      category: state.activeSet!.category,
      correctAnswers: state.correctCount,
      wrongAnswers: state.wrongCount,
      percentage: percentage,
      timeTakenInSeconds:
          state.questions.length * state.totalDurationSeconds,
      date: DateTime.now(),
    );

    await db.saveQuizResult(user.uid, result);

    final authNotifier = ref.read(authProvider.notifier);
    await authNotifier.incrementQuizzes();
  }
}

final quizProvider = NotifierProvider<QuizNotifier, QuizState>(() {
  return QuizNotifier();
});
