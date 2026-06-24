import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_profile.dart';
import '../models/flashcard.dart';
import '../models/flashcard_set.dart';
import '../models/quiz_result.dart';
import '../models/leaderboard_entry.dart';

abstract class DatabaseService {
  Future<UserProfile?> getUserProfile(String uid);
  Future<void> saveUserProfile(UserProfile profile);
  Future<List<FlashcardSet>> getFlashcardSets(String uid);
  Future<void> saveFlashcardSet(String uid, FlashcardSet set);
  Future<void> deleteFlashcardSet(String uid, String setId);
  Future<List<QuizResult>> getQuizResults(String uid);
  Future<void> saveQuizResult(String uid, QuizResult result);
  Future<List<LeaderboardEntry>> getLeaderboard(String type); // 'weekly' or 'global'
  Future<void> updateLeaderboardScore(String uid, String username, int score, List<String> badges);
}

class FirestoreDatabaseService implements DatabaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  Future<UserProfile?> getUserProfile(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    return UserProfile.fromJson(doc.data()!);
  }

  @override
  Future<void> saveUserProfile(UserProfile profile) async {
    await _firestore.collection('users').doc(profile.uid).set(profile.toJson(), SetOptions(merge: true));
  }

  @override
  Future<List<FlashcardSet>> getFlashcardSets(String uid) async {
    final snapshot = await _firestore.collection('users').doc(uid).collection('flashcard_sets').get();
    return snapshot.docs.map((doc) => FlashcardSet.fromJson(doc.data())).toList();
  }

  @override
  Future<void> saveFlashcardSet(String uid, FlashcardSet set) async {
    await _firestore
        .collection('users')
        .doc(uid)
        .collection('flashcard_sets')
        .doc(set.id)
        .set(set.toJson(), SetOptions(merge: true));
  }

  @override
  Future<void> deleteFlashcardSet(String uid, String setId) async {
    await _firestore
        .collection('users')
        .doc(uid)
        .collection('flashcard_sets')
        .doc(setId)
        .delete();
  }

  @override
  Future<List<QuizResult>> getQuizResults(String uid) async {
    final snapshot = await _firestore
        .collection('users')
        .doc(uid)
        .collection('quiz_results')
        .orderBy('date', descending: true)
        .get();
    return snapshot.docs.map((doc) => QuizResult.fromJson(doc.data())).toList();
  }

  @override
  Future<void> saveQuizResult(String uid, QuizResult result) async {
    await _firestore
        .collection('users')
        .doc(uid)
        .collection('quiz_results')
        .doc(result.id)
        .set(result.toJson());
  }

  @override
  Future<List<LeaderboardEntry>> getLeaderboard(String type) async {
    final snapshot = await _firestore
        .collection('leaderboard_${type}')
        .orderBy('score', descending: true)
        .limit(20)
        .get();
    
    int rank = 1;
    return snapshot.docs.map((doc) {
      final data = doc.data();
      return LeaderboardEntry(
        userId: doc.id,
        username: data['username'] ?? 'Student',
        rank: rank++,
        score: data['score'] ?? 0,
        badges: List<String>.from(data['badges'] ?? []),
      );
    }).toList();
  }

  @override
  Future<void> updateLeaderboardScore(String uid, String username, int score, List<String> badges) async {
    final data = {
      'username': username,
      'score': score,
      'badges': badges,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    await _firestore.collection('leaderboard_global').doc(uid).set(data, SetOptions(merge: true));
    await _firestore.collection('leaderboard_weekly').doc(uid).set(data, SetOptions(merge: true));
  }
}

class MockDatabaseService implements DatabaseService {
  final SharedPreferences _prefs;

  MockDatabaseService(this._prefs) {
    _initStarterSetsIfNeeded();
    _initMockLeaderboardsIfNeeded();
  }

  void _initStarterSetsIfNeeded() {
    final key = 'mock_initialized_starter_sets';
    if (_prefs.getBool(key) == true) return;

    final starters = [
      FlashcardSet(
        id: 'starter_programming',
        name: 'Flutter Basics',
        description: 'Core concepts of building apps with Flutter.',
        category: 'Programming',
        cards: [
          Flashcard(
            id: 'p1',
            question: 'What is Flutter?',
            answer: 'Flutter is an open-source UI software development kit created by Google, used to develop cross-platform applications from a single codebase.',
            difficulty: CardDifficulty.easy,
          ),
          Flashcard(
            id: 'p2',
            question: 'What is a Widget in Flutter?',
            answer: 'Everything in Flutter is a Widget! Widgets are the basic building blocks of a Flutter app\'s user interface, defining structure and style.',
            difficulty: CardDifficulty.easy,
          ),
          Flashcard(
            id: 'p3',
            question: 'What is the difference between StatelessWidget and StatefulWidget?',
            answer: 'StatelessWidget is immutable, meaning its properties cannot change once built. StatefulWidget is mutable and can maintain local state that rebuilds the UI dynamically.',
            difficulty: CardDifficulty.medium,
          ),
          Flashcard(
            id: 'p4',
            question: 'What does the "pubspec.yaml" file do?',
            answer: 'It defines the metadata, dependencies, assets, and font configurations for a Flutter project.',
            difficulty: CardDifficulty.easy,
          ),
          Flashcard(
            id: 'p5',
            question: 'How does Hot Reload differ from Hot Restart?',
            answer: 'Hot Reload injects updated source code files into the Dart VM, preserving the current app state. Hot Restart rebuilds the widget tree and resets the app state back to default.',
            difficulty: CardDifficulty.hard,
          ),
        ],
      ),
      FlashcardSet(
        id: 'starter_math',
        name: 'Algebraic Formulas',
        description: 'Crucial algebraic equations and formulas for daily math.',
        category: 'Mathematics',
        cards: [
          Flashcard(
            id: 'm1',
            question: 'What is the Quadratic Formula?',
            answer: 'x = (-b ± √(b² - 4ac)) / 2a',
            difficulty: CardDifficulty.medium,
          ),
          Flashcard(
            id: 'm2',
            question: 'What is the Pythagorean Theorem?',
            answer: 'a² + b² = c², where c is the hypotenuse of a right-angled triangle.',
            difficulty: CardDifficulty.easy,
          ),
          Flashcard(
            id: 'm3',
            question: 'State the difference of squares formula.',
            answer: 'a² - b² = (a - b)(a + b)',
            difficulty: CardDifficulty.easy,
          ),
        ],
      ),
      FlashcardSet(
        id: 'starter_science',
        name: 'Chemical Elements & Atoms',
        description: 'Basic chemistry and physics of elements.',
        category: 'Science',
        cards: [
          Flashcard(
            id: 's1',
            question: 'What is the atomic number of Oxygen?',
            answer: 'Oxygen has an atomic number of 8.',
            difficulty: CardDifficulty.easy,
          ),
          Flashcard(
            id: 's2',
            question: 'What is Avogadro\'s number?',
            answer: 'Avogadro\'s number is approximately 6.022 × 10²³ molecules per mole.',
            difficulty: CardDifficulty.hard,
          ),
          Flashcard(
            id: 's3',
            question: 'What chemical element has the symbol Au?',
            answer: 'Au is the chemical symbol for Gold (from the Latin word Aurum).',
            difficulty: CardDifficulty.medium,
          ),
        ],
      ),
      FlashcardSet(
        id: 'starter_history',
        name: 'Ancient Civilizations',
        description: 'Discover the mysteries of ancient Egypt and Rome.',
        category: 'History',
        cards: [
          Flashcard(
            id: 'h1',
            question: 'Who was the first Emperor of the Roman Empire?',
            answer: 'Augustus Caesar (originally named Octavian), who came to power in 27 BC.',
            difficulty: CardDifficulty.medium,
          ),
          Flashcard(
            id: 'h2',
            question: 'What river was vital to the ancient Egyptian civilization?',
            answer: 'The Nile River, which provided yearly flooding, fertile soil, and transportation.',
            difficulty: CardDifficulty.easy,
          ),
          Flashcard(
            id: 'h3',
            question: 'What is the Code of Hammurabi?',
            answer: 'One of the earliest and most complete written legal codes, proclaimed by the Babylonian king Hammurabi (c. 1750 BC). Known for "an eye for an eye".',
            difficulty: CardDifficulty.hard,
          ),
        ],
      ),
      FlashcardSet(
        id: 'starter_gk',
        name: 'World Capitals',
        description: 'Test your geography knowledge of countries and capitals.',
        category: 'General Knowledge',
        cards: [
          Flashcard(
            id: 'g1',
            question: 'What is the capital of Australia?',
            answer: 'Canberra (often confused with Sydney or Melbourne).',
            difficulty: CardDifficulty.medium,
          ),
          Flashcard(
            id: 'g2',
            question: 'What is the capital of Japan?',
            answer: 'Tokyo.',
            difficulty: CardDifficulty.easy,
          ),
          Flashcard(
            id: 'g3',
            question: 'What is the capital of Canada?',
            answer: 'Ottawa.',
            difficulty: CardDifficulty.medium,
          ),
          Flashcard(
            id: 'g4',
            question: 'What is the capital of Brazil?',
            answer: 'Brasília.',
            difficulty: CardDifficulty.hard,
          ),
        ],
      ),
    ];

    for (var set in starters) {
      _prefs.setString('mock_set_global_${set.id}', json.encode(set.toJson()));
    }
    _prefs.setBool(key, true);
  }

  void _initMockLeaderboardsIfNeeded() {
    final key = 'mock_initialized_leaderboards';
    if (_prefs.getBool(key) == true) return;

    final mockWeekly = [
      {'userId': 'l1', 'username': 'Priya_Tamil', 'score': 2450, 'badges': ['Genius', 'Quiz Master']},
      {'userId': 'l2', 'username': 'CodeWizard', 'score': 2100, 'badges': ['Fast Learner', 'Quiz Master']},
      {'userId': 'l3', 'username': 'Elena_R', 'score': 1850, 'badges': ['Beginner', 'Fast Learner']},
      {'userId': 'l4', 'username': 'Rohan_Sharma', 'score': 1600, 'badges': ['Quiz Master']},
      {'userId': 'l5', 'username': 'CuriousCat', 'score': 1200, 'badges': ['Beginner']},
    ];

    final mockGlobal = [
      {'userId': 'g_l1', 'username': 'Anya_Petrova', 'score': 14200, 'badges': ['Genius', 'Quiz Master', 'Fast Learner']},
      {'userId': 'g_l2', 'username': 'Priya_Tamil', 'score': 9800, 'badges': ['Genius', 'Quiz Master']},
      {'userId': 'g_l3', 'username': 'CodeWizard', 'score': 8400, 'badges': ['Fast Learner', 'Quiz Master']},
      {'userId': 'g_l4', 'username': 'Sam_Geek', 'score': 7200, 'badges': ['Quiz Master']},
      {'userId': 'g_l5', 'username': 'QuizEinstein', 'score': 6900, 'badges': ['Genius']},
    ];

    _prefs.setString('mock_leaderboard_weekly', json.encode(mockWeekly));
    _prefs.setString('mock_leaderboard_global', json.encode(mockGlobal));
    _prefs.setBool(key, true);
  }

  @override
  Future<UserProfile?> getUserProfile(String uid) async {
    final key = 'mock_user_profile_$uid';
    final userStr = _prefs.getString(key);
    if (userStr == null) return null;
    return UserProfile.fromJson(json.decode(userStr));
  }

  @override
  Future<void> saveUserProfile(UserProfile profile) async {
    final key = 'mock_user_profile_${profile.uid}';
    await _prefs.setString(key, json.encode(profile.toJson()));
    // Keep auth user updated
    final currentUserStr = _prefs.getString('mock_current_user');
    if (currentUserStr != null) {
      final currentUser = UserProfile.fromJson(json.decode(currentUserStr));
      if (currentUser.uid == profile.uid) {
        await _prefs.setString('mock_current_user', json.encode(profile.toJson()));
      }
    }
  }

  @override
  Future<List<FlashcardSet>> getFlashcardSets(String uid) async {
    final keys = _prefs.getKeys();
    final Map<String, FlashcardSet> setsMap = {};
    for (var key in keys) {
      if (key.startsWith('mock_set_global_') || key.startsWith('mock_set_${uid}_')) {
        final val = _prefs.getString(key);
        if (val != null) {
          final set = FlashcardSet.fromJson(json.decode(val));
          // User specific sets will overwrite global sets if they have the same ID
          setsMap[set.id] = set;
        }
      }
    }
    return setsMap.values.toList();
  }

  @override
  Future<void> saveFlashcardSet(String uid, FlashcardSet set) async {
    final key = 'mock_set_${uid}_${set.id}';
    await _prefs.setString(key, json.encode(set.toJson()));
  }

  @override
  Future<void> deleteFlashcardSet(String uid, String setId) async {
    final key = 'mock_set_${uid}_$setId';
    await _prefs.remove(key);
  }

  @override
  Future<List<QuizResult>> getQuizResults(String uid) async {
    final key = 'mock_quiz_results_$uid';
    final resultsStr = _prefs.getString(key) ?? '[]';
    final List<dynamic> list = json.decode(resultsStr);
    return list.map((item) => QuizResult.fromJson(item)).toList();
  }

  @override
  Future<void> saveQuizResult(String uid, QuizResult result) async {
    final key = 'mock_quiz_results_$uid';
    final resultsStr = _prefs.getString(key) ?? '[]';
    final List<dynamic> list = json.decode(resultsStr);
    list.add(result.toJson());
    await _prefs.setString(key, json.encode(list));
  }

  @override
  Future<List<LeaderboardEntry>> getLeaderboard(String type) async {
    final key = 'mock_leaderboard_$type';
    final dataStr = _prefs.getString(key) ?? '[]';
    final List<dynamic> list = json.decode(dataStr);
    
    // Sort descending by score
    list.sort((a, b) => (b['score'] as int).compareTo(a['score'] as int));

    int rank = 1;
    return list.map((item) => LeaderboardEntry(
      userId: item['userId'] ?? 'user_${rank}',
      username: item['username'] ?? 'Student',
      rank: rank++,
      score: item['score'] ?? 0,
      badges: List<String>.from(item['badges'] ?? []),
    )).toList();
  }

  @override
  Future<void> updateLeaderboardScore(String uid, String username, int score, List<String> badges) async {
    for (var type in ['weekly', 'global']) {
      final key = 'mock_leaderboard_$type';
      final dataStr = _prefs.getString(key) ?? '[]';
      final List<dynamic> list = json.decode(dataStr);
      
      final index = list.indexWhere((item) => item['userId'] == uid || item['username'] == username);
      if (index != -1) {
        final existingScore = list[index]['score'] as int? ?? 0;
        list[index]['score'] = existingScore + score; // Add up score
        list[index]['badges'] = badges;
      } else {
        list.add({
          'userId': uid,
          'username': username,
          'score': score,
          'badges': badges,
        });
      }
      await _prefs.setString(key, json.encode(list));
    }
  }
}
