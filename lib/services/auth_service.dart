import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_profile.dart';

abstract class AuthService {
  Stream<UserProfile?> get authStateChanges;
  UserProfile? get currentUser;
  Future<UserProfile> signInWithEmailAndPassword(String email, String password);
  Future<UserProfile> signUpWithEmailAndPassword(String email, String password, String displayName);
  Future<UserProfile> signInWithGoogle();
  Future<void> sendPasswordResetEmail(String email);
  Future<void> signOut();
}

class FirebaseAuthService implements AuthService {
  final fb.FirebaseAuth _fbAuth = fb.FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();
  
  final _controller = StreamController<UserProfile?>.broadcast();

  FirebaseAuthService() {
    _fbAuth.authStateChanges().listen((fbUser) {
      if (fbUser != null) {
        _controller.add(UserProfile(
          uid: fbUser.uid,
          email: fbUser.email ?? '',
          displayName: fbUser.displayName ?? 'Student',
          photoUrl: fbUser.photoURL,
        ));
      } else {
        _controller.add(null);
      }
    });
  }

  @override
  Stream<UserProfile?> get authStateChanges => _controller.stream;

  @override
  UserProfile? get currentUser {
    final user = _fbAuth.currentUser;
    if (user == null) return null;
    return UserProfile(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName ?? 'Student',
      photoUrl: user.photoURL,
    );
  }

  @override
  Future<UserProfile> signInWithEmailAndPassword(String email, String password) async {
    final credential = await _fbAuth.signInWithEmailAndPassword(email: email, password: password);
    final user = credential.user!;
    if (!user.emailVerified) {
      await _fbAuth.signOut();
      throw Exception('Please verify your email before logging in. Check your inbox.');
    }
    return UserProfile(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName ?? 'Student',
    );
  }

  @override
  Future<UserProfile> signUpWithEmailAndPassword(String email, String password, String displayName) async {
    final credential = await _fbAuth.createUserWithEmailAndPassword(email: email, password: password);
    final user = credential.user!;
    await user.updateDisplayName(displayName);
    await user.sendEmailVerification();
    
    // Sign out the user immediately so they must verify before logging in
    await _fbAuth.signOut();
    
    return UserProfile(
      uid: user.uid,
      email: user.email ?? '',
      displayName: displayName,
    );
  }

  @override
  Future<UserProfile> signInWithGoogle() async {
    fb.UserCredential userCredential;

    if (kIsWeb) {
      // On web, use Firebase Auth's signInWithPopup directly.
      // This avoids needing a Google client ID meta tag.
      final googleProvider = fb.GoogleAuthProvider();
      googleProvider.addScope('email');
      googleProvider.addScope('profile');
      userCredential = await _fbAuth.signInWithPopup(googleProvider);
    } else {
      // On mobile, use the google_sign_in package
      await _googleSignIn.signOut();
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        throw Exception('Google Sign-In canceled by user.');
      }
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final fb.AuthCredential credential = fb.GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      userCredential = await _fbAuth.signInWithCredential(credential);
    }

    final user = userCredential.user!;

    // Sync Google account data onto the Firebase user profile if missing
    final googleDisplayName = user.displayName ?? 'Google Student';
    final googlePhotoUrl = user.photoURL;

    return UserProfile(
      uid: user.uid,
      email: user.email ?? '',
      displayName: googleDisplayName,
      photoUrl: googlePhotoUrl,
    );
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    await _fbAuth.sendPasswordResetEmail(email: email);
  }

  @override
  Future<void> signOut() async {
    if (!kIsWeb) {
      await _googleSignIn.signOut();
    }
    await _fbAuth.signOut();
  }
}

class MockAuthService implements AuthService {
  final SharedPreferences _prefs;
  final _controller = StreamController<UserProfile?>.broadcast();
  UserProfile? _currentUser;

  MockAuthService(this._prefs) {
    _loadUser();
  }

  void _loadUser() {
    final userStr = _prefs.getString('mock_current_user');
    if (userStr != null) {
      _currentUser = UserProfile.fromJson(json.decode(userStr));
      _controller.add(_currentUser);
    } else {
      _currentUser = null;
      _controller.add(null);
    }
  }

  Future<void> _saveUser(UserProfile? user) async {
    _currentUser = user;
    if (user != null) {
      await _prefs.setString('mock_current_user', json.encode(user.toJson()));
      // Save to registered list as well
      final usersListStr = _prefs.getString('mock_registered_users') ?? '[]';
      final List<dynamic> usersList = json.decode(usersListStr);
      if (!usersList.any((u) => u['uid'] == user.uid)) {
        usersList.add({
          'uid': user.uid,
          'email': user.email,
          'password': 'password123', // dummy
          'displayName': user.displayName,
          'profile': user.toJson(),
        });
        await _prefs.setString('mock_registered_users', json.encode(usersList));
      }
    } else {
      await _prefs.remove('mock_current_user');
    }
    _controller.add(_currentUser);
  }

  @override
  Stream<UserProfile?> get authStateChanges => _controller.stream;

  @override
  UserProfile? get currentUser => _currentUser;

  @override
  Future<UserProfile> signInWithEmailAndPassword(String email, String password) async {
    await Future.delayed(const Duration(milliseconds: 500)); // Simulate network latency
    final usersListStr = _prefs.getString('mock_registered_users') ?? '[]';
    final List<dynamic> usersList = json.decode(usersListStr);

    final userJson = usersList.firstWhere(
      (u) => u['email'].toString().toLowerCase() == email.toLowerCase(),
      orElse: () => null,
    );

    if (userJson == null) {
      throw Exception('User not found. Please sign up.');
    }
    if (userJson['password'] != password) {
      throw Exception('Incorrect password.');
    }

    final profile = UserProfile.fromJson(userJson['profile'] ?? userJson);
    await _saveUser(profile);
    return profile;
  }

  @override
  Future<UserProfile> signUpWithEmailAndPassword(String email, String password, String displayName) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final usersListStr = _prefs.getString('mock_registered_users') ?? '[]';
    final List<dynamic> usersList = json.decode(usersListStr);

    if (usersList.any((u) => u['email'].toString().toLowerCase() == email.toLowerCase())) {
      throw Exception('Email already in use.');
    }

    final uid = 'mock_uid_${DateTime.now().millisecondsSinceEpoch}';
    final profile = UserProfile(
      uid: uid,
      email: email,
      displayName: displayName,
      badges: ['Beginner'], // Initial badge
    );

    usersList.add({
      'uid': uid,
      'email': email,
      'password': password,
      'displayName': displayName,
      'profile': profile.toJson(),
    });

    await _prefs.setString('mock_registered_users', json.encode(usersList));
    await _saveUser(profile);
    return profile;
  }

  @override
  Future<UserProfile> signInWithGoogle() async {
    await Future.delayed(const Duration(milliseconds: 600));
    final email = 'google.student@flashmaster.com';
    final displayName = 'Google Scholar';
    final uid = 'mock_google_uid_12345';

    final usersListStr = _prefs.getString('mock_registered_users') ?? '[]';
    final List<dynamic> usersList = json.decode(usersListStr);

    var userJson = usersList.firstWhere(
      (u) => u['uid'] == uid,
      orElse: () => null,
    );

    UserProfile profile;
    if (userJson == null) {
      profile = UserProfile(
        uid: uid,
        email: email,
        displayName: displayName,
        badges: ['Beginner'],
      );
      usersList.add({
        'uid': uid,
        'email': email,
        'password': 'google_sign_in_dummy',
        'displayName': displayName,
        'profile': profile.toJson(),
      });
      await _prefs.setString('mock_registered_users', json.encode(usersList));
    } else {
      profile = UserProfile.fromJson(userJson['profile'] ?? userJson);
    }

    await _saveUser(profile);
    return profile;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    await Future.delayed(const Duration(milliseconds: 400));
    // Simulate reset link sent
  }

  @override
  Future<void> signOut() async {
    await _saveUser(null);
  }
}
