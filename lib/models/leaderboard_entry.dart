class LeaderboardEntry {
  final String userId;
  final String username;
  final int rank;
  final int score;
  final List<String> badges;

  LeaderboardEntry({
    required this.userId,
    required this.username,
    required this.rank,
    required this.score,
    required this.badges,
  });

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'username': username,
      'rank': rank,
      'score': score,
      'badges': badges,
    };
  }

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return LeaderboardEntry(
      userId: json['userId'] as String,
      username: json['username'] as String? ?? 'Anonymous',
      rank: json['rank'] as int? ?? 0,
      score: json['score'] as int? ?? 0,
      badges: List<String>.from(json['badges'] ?? []),
    );
  }
}
