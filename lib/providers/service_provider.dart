import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden in ProviderScope');
});

final useFirebaseProvider = Provider<bool>((ref) {
  try {
    return Firebase.apps.isNotEmpty;
  } catch (e) {
    return false;
  }
});

final authServiceProvider = Provider<AuthService>((ref) {
  final useFirebase = ref.watch(useFirebaseProvider);
  if (useFirebase) {
    return FirebaseAuthService();
  } else {
    final prefs = ref.watch(sharedPreferencesProvider);
    return MockAuthService(prefs);
  }
});

final databaseServiceProvider = Provider<DatabaseService>((ref) {
  final useFirebase = ref.watch(useFirebaseProvider);
  if (useFirebase) {
    return FirestoreDatabaseService();
  } else {
    final prefs = ref.watch(sharedPreferencesProvider);
    return MockDatabaseService(prefs);
  }
});

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});
