import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AuthController extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;

  Map<String, dynamic>? _currentUser; // store logged-in user info
  Map<String, dynamic>? get currentUser => _currentUser;

  /// LOGIN — returns user role (admin / user)
  Future<String?> login({
    required String username,
    required String password,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final snapshot = await _firestore
          .collection('users')
          .where('username', isEqualTo: username)
          .where('password', isEqualTo: password)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        final userData = snapshot.docs.first.data();
        _currentUser = userData; // store logged-in user
        final role = userData['role'];

        _isLoading = false;
        notifyListeners();

        return role; // admin or user
      } else {
        _error = "Invalid username or password";
        _isLoading = false;
        notifyListeners();
        return null;
      }
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  /// GET FULL NAME OR DISPLAY NAME
  String getFullName() {
    if (_currentUser == null) return 'User';
    return _currentUser!['fullName'] ?? _currentUser!['username'] ?? 'User';
  }

  /// REGISTER — default role = user
  Future<bool> register({
    required String username,
    required String password,
    String role = 'user',
    String? fullName,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final existing = await _firestore
          .collection('users')
          .where('username', isEqualTo: username)
          .limit(1)
          .get();

      if (existing.docs.isNotEmpty) {
        _error = "Username already taken";
        _isLoading = false;
        notifyListeners();
        return false;
      }

      await _firestore.collection('users').add({
        'username': username,
        'password': password, // ⚠️ hash later
        'role': role,
        'fullName': fullName ?? username,
        'createdAt': FieldValue.serverTimestamp(),
      });

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
}
