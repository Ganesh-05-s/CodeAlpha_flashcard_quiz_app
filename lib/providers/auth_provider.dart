import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_profile.dart';
import 'service_provider.dart';

class AuthStateNotifier extends AsyncNotifier<UserProfile?> {
  @override
  Future<UserProfile?> build() async {
    final authService = ref.read(authServiceProvider);
    // Listen to auth state changes and sync the full profile from auth provider
    authService.authStateChanges.listen((user) async {
      if (user != null) {
        await refreshProfile(
          user.uid,
          user.email,
          user.displayName,
          photoUrl: user.photoUrl,
        );
      } else {
        state = const AsyncValue.data(null);
      }
    });
    return null;
  }

  Future<void> refreshProfile(
      String uid, String email, String displayName, {String? photoUrl}) async {
    final db = ref.read(databaseServiceProvider);
    try {
      var profile = await db.getUserProfile(uid);
      if (profile == null) {
        // First sign-in: create a brand-new profile with the auth data
        profile = UserProfile(
          uid: uid,
          email: email,
          displayName: displayName,
          photoUrl: photoUrl,
          badges: ['Beginner'],
        );
      } else {
        // Always sync the latest auth data (name/email/photo) into the profile.
        // This is critical for Google Sign-In where the provider is the source
        // of truth for identity fields.
        profile = profile.copyWith(
          displayName: displayName,
          email: email,
          photoUrl: photoUrl ?? profile.photoUrl,
        );
      }
      await db.saveUserProfile(profile);
      state = AsyncValue.data(profile);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> signIn(String email, String password) async {
    state = const AsyncValue.loading();
    final auth = ref.read(authServiceProvider);
    try {
      final user = await auth.signInWithEmailAndPassword(email, password);
      await refreshProfile(user.uid, user.email, user.displayName, photoUrl: user.photoUrl);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  Future<void> signUp(
      String email, String password, String displayName) async {
    state = const AsyncValue.loading();
    final auth = ref.read(authServiceProvider);
    try {
      final user =
          await auth.signUpWithEmailAndPassword(email, password, displayName);
      await refreshProfile(user.uid, user.email, user.displayName, photoUrl: user.photoUrl);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  Future<void> signInWithGoogle() async {
    state = const AsyncValue.loading();
    final auth = ref.read(authServiceProvider);
    try {
      final user = await auth.signInWithGoogle();
      // Pass all identity fields from the Google account to the profile sync
      await refreshProfile(
        user.uid,
        user.email,
        user.displayName,
        photoUrl: user.photoUrl,
      );
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  Future<void> resetPassword(String email) async {
    final auth = ref.read(authServiceProvider);
    await auth.sendPasswordResetEmail(email);
  }

  Future<void> signOut() async {
    state = const AsyncValue.loading();
    final auth = ref.read(authServiceProvider);
    try {
      await auth.signOut();
      state = const AsyncValue.data(null);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> updateProfileName(String newName) async {
    final currentProfile = state.value;
    if (currentProfile == null) return;

    final updated = currentProfile.copyWith(displayName: newName);
    state = AsyncValue.data(updated);

    final db = ref.read(databaseServiceProvider);
    await db.saveUserProfile(updated);
  }

  Future<void> incrementQuizzes() async {
    final currentProfile = state.value;
    if (currentProfile == null) return;

    final newCount = currentProfile.totalQuizzesCompleted + 1;
    List<String> newBadges = List.from(currentProfile.badges);

    if (newCount >= 1 && !newBadges.contains('Beginner')) {
      newBadges.add('Beginner');
    }
    if (newCount >= 5 && !newBadges.contains('Fast Learner')) {
      newBadges.add('Fast Learner');
    }
    if (newCount >= 10 && !newBadges.contains('Quiz Master')) {
      newBadges.add('Quiz Master');
    }
    if (newCount >= 20 && !newBadges.contains('Genius')) {
      newBadges.add('Genius');
    }

    final updated = currentProfile.copyWith(
      totalQuizzesCompleted: newCount,
      badges: newBadges,
    );
    state = AsyncValue.data(updated);

    final db = ref.read(databaseServiceProvider);
    await db.saveUserProfile(updated);

    await db.updateLeaderboardScore(
        updated.uid, updated.displayName, 100, newBadges);
  }

  Future<void> incrementCardsStudied(int count) async {
    final currentProfile = state.value;
    if (currentProfile == null) return;

    int newStreak = currentProfile.dailyStreak;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final lastStudy = currentProfile.lastStudyDate;

    if (lastStudy == null) {
      newStreak = 1;
    } else {
      final lastStudyDay =
          DateTime(lastStudy.year, lastStudy.month, lastStudy.day);
      final difference = today.difference(lastStudyDay).inDays;
      if (difference == 1) {
        newStreak += 1;
      } else if (difference > 1) {
        newStreak = 1;
      }
    }

    final updated = currentProfile.copyWith(
      totalCardsStudied: currentProfile.totalCardsStudied + count,
      dailyStreak: newStreak,
      lastStudyDate: now,
    );
    state = AsyncValue.data(updated);

    final db = ref.read(databaseServiceProvider);
    await db.saveUserProfile(updated);
  }

  Future<void> addStudyTime(double minutes) async {
    final currentProfile = state.value;
    if (currentProfile == null) return;

    final updated = currentProfile.copyWith(
      dailyStudyTimeMinutes:
          currentProfile.dailyStudyTimeMinutes + minutes,
    );
    state = AsyncValue.data(updated);

    final db = ref.read(databaseServiceProvider);
    await db.saveUserProfile(updated);
  }
}

final authProvider =
    AsyncNotifierProvider<AuthStateNotifier, UserProfile?>(() {
  return AuthStateNotifier();
});
