class UserProfile {
  final String uid;
  final String email;
  final String displayName;
  final String? photoUrl;
  final int totalCardsStudied;
  final int totalQuizzesCompleted;
  final int dailyStreak;
  final DateTime? lastStudyDate;
  final double dailyStudyTimeMinutes; // Total minutes studied today
  final List<String> badges; // Beginner, Fast Learner, Quiz Master, Genius

  UserProfile({
    required this.uid,
    required this.email,
    required this.displayName,
    this.photoUrl,
    this.totalCardsStudied = 0,
    this.totalQuizzesCompleted = 0,
    this.dailyStreak = 0,
    this.lastStudyDate,
    this.dailyStudyTimeMinutes = 0.0,
    this.badges = const [],
  });

  UserProfile copyWith({
    String? uid,
    String? email,
    String? displayName,
    String? photoUrl,
    int? totalCardsStudied,
    int? totalQuizzesCompleted,
    int? dailyStreak,
    DateTime? lastStudyDate,
    double? dailyStudyTimeMinutes,
    List<String>? badges,
  }) {
    return UserProfile(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      totalCardsStudied: totalCardsStudied ?? this.totalCardsStudied,
      totalQuizzesCompleted: totalQuizzesCompleted ?? this.totalQuizzesCompleted,
      dailyStreak: dailyStreak ?? this.dailyStreak,
      lastStudyDate: lastStudyDate ?? this.lastStudyDate,
      dailyStudyTimeMinutes: dailyStudyTimeMinutes ?? this.dailyStudyTimeMinutes,
      badges: badges ?? this.badges,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'email': email,
      'displayName': displayName,
      'photoUrl': photoUrl,
      'totalCardsStudied': totalCardsStudied,
      'totalQuizzesCompleted': totalQuizzesCompleted,
      'dailyStreak': dailyStreak,
      'lastStudyDate': lastStudyDate?.toIso8601String(),
      'dailyStudyTimeMinutes': dailyStudyTimeMinutes,
      'badges': badges,
    };
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      uid: json['uid'] as String,
      email: json['email'] as String? ?? '',
      displayName: json['displayName'] as String? ?? 'Student',
      photoUrl: json['photoUrl'] as String?,
      totalCardsStudied: json['totalCardsStudied'] as int? ?? 0,
      totalQuizzesCompleted: json['totalQuizzesCompleted'] as int? ?? 0,
      dailyStreak: json['dailyStreak'] as int? ?? 0,
      lastStudyDate: json['lastStudyDate'] != null 
          ? DateTime.tryParse(json['lastStudyDate'] as String) 
          : null,
      dailyStudyTimeMinutes: (json['dailyStudyTimeMinutes'] as num? ?? 0.0).toDouble(),
      badges: List<String>.from(json['badges'] ?? []),
    );
  }
}
