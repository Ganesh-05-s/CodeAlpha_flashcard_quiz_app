import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/auth_provider.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/signup_screen.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/navigation_shell.dart';
import '../screens/home/home_screen.dart';
import '../screens/flashcards/flashcard_list_screen.dart';
import '../screens/flashcards/flashcard_study_screen.dart';
import '../screens/flashcards/flashcard_edit_screen.dart';
import '../screens/quiz/quiz_setup_screen.dart';
import '../screens/quiz/quiz_play_screen.dart';
import '../screens/quiz/quiz_result_screen.dart';
import '../screens/leaderboard/leaderboard_screen.dart';
import '../screens/profile/profile_screen.dart';

/// A ChangeNotifier that listens to Riverpod's authProvider and notifies GoRouter
/// to re-evaluate its redirect without recreating the entire router.
class _GoRouterRefreshListenable extends ChangeNotifier {
  _GoRouterRefreshListenable(Ref ref) {
    ref.listen(authProvider, (_, __) {
      notifyListeners();
    });
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  // Create a refresh listenable that triggers redirect re-evaluation
  // whenever the auth state changes (login, logout, profile update, etc.)
  final refreshListenable = _GoRouterRefreshListenable(ref);

  // Dispose the refresh listenable when the provider is disposed
  ref.onDispose(() => refreshListenable.dispose());

  return GoRouter(
    initialLocation: '/home',
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      // Read the CURRENT auth state at redirect time (not watched)
      final user = ref.read(authProvider).value;
      final isLoggingIn = state.matchedLocation == '/login' ||
          state.matchedLocation == '/signup' ||
          state.matchedLocation == '/forgot-password';

      if (user == null) {
        // If not logged in and not on auth screens, send to login
        return isLoggingIn ? null : '/login';
      }

      // If logged in and on auth screens, redirect to home
      if (isLoggingIn) {
        return '/home';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/signup',
        builder: (context, state) => const SignUpScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => NavigationShell(child: child),
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, state) => const HomeScreen(),
          ),
          GoRoute(
            path: '/flashcards',
            builder: (context, state) => const FlashcardListScreen(),
            routes: [
              GoRoute(
                path: 'study/:setId',
                builder: (context, state) {
                  final setId = state.pathParameters['setId']!;
                  return FlashcardStudyScreen(setId: setId);
                },
              ),
              GoRoute(
                path: 'edit/:setId',
                builder: (context, state) {
                  final setId = state.pathParameters['setId']!;
                  return FlashcardEditScreen(setId: setId);
                },
              ),
            ],
          ),
          GoRoute(
            path: '/quiz',
            builder: (context, state) => const QuizSetupScreen(),
            routes: [
              GoRoute(
                path: 'play/:setId/:type',
                builder: (context, state) {
                  final setId = state.pathParameters['setId']!;
                  final typeString = state.pathParameters['type']!;
                  return QuizPlayScreen(setId: setId, typeString: typeString);
                },
              ),
              GoRoute(
                path: 'result',
                builder: (context, state) => const QuizResultScreen(),
              ),
            ],
          ),
          GoRoute(
            path: '/leaderboard',
            builder: (context, state) => const LeaderboardScreen(),
          ),
          GoRoute(
            path: '/profile',
            builder: (context, state) => const ProfileScreen(),
          ),
        ],
      ),
    ],
  );
});
