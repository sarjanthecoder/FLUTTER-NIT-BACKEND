import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/auth_service.dart';

class AuthProvider with ChangeNotifier {
  final AuthService _authService = AuthService();
  User? _user;
  Map<String, dynamic>? _userProfile;
  bool _isLoading = true;
  StreamSubscription? _profileSubscription;

  AuthProvider() {
    // Listen to Firebase Auth state changes
    _authService.user.listen((firebaseUser) {
      _user = firebaseUser;
      _profileSubscription?.cancel();

      if (firebaseUser != null) {
        // Listen to Firestore profile updates (real-time snapshot updates)
        _profileSubscription = _authService.getUserProfile(firebaseUser.uid).listen((snap) {
          if (snap.exists) {
            _userProfile = snap.data();
          } else {
            _userProfile = null;
          }
          _isLoading = false;
          notifyListeners();
        });
      } else {
        _userProfile = null;
        _isLoading = false;
        notifyListeners();
      }
    });
  }

  User? get user => _user;
  Map<String, dynamic>? get userProfile => _userProfile;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _user != null;

  String? get role => _userProfile?['role'];
  bool get isApproved => _userProfile?['isApproved'] ?? false;

  // Log in helper
  Future<void> login(String email, String password) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _authService.signIn(email, password);
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  // Register helper
  Future<void> register({
    required String email,
    required String password,
    required String displayName,
    required String phone,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _authService.register(
        email: email,
        password: password,
        displayName: displayName,
        phone: phone,
      );
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  // Log out helper
  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();
    await _authService.signOut();
  }

  @override
  void dispose() {
    _profileSubscription?.cancel();
    super.dispose();
  }
}
