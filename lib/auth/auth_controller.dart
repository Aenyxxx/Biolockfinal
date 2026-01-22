import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AuthController extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Login with username and password stored in Firestore
  Future<bool> login({required String username, required String password}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Query the 'users' collection
      final snapshot = await _firestore
          .collection('users')
          .where('username', isEqualTo: username)
          .where('password', isEqualTo: password)
          .get();

      _isLoading = false;

      if (snapshot.docs.isNotEmpty) {
        // Login success
        return true;
      } else {
        _error = "Invalid username or password";
        return false;
      }
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      return false;
    } finally {
      notifyListeners();
    }
  }

  /// Register a new user (store username & password in Firestore)
  Future<bool> register({required String username, required String password}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Check if username already exists
      final existing = await _firestore
          .collection('users')
          .where('username', isEqualTo: username)
          .get();

      if (existing.docs.isNotEmpty) {
        _error = "Username already taken";
        _isLoading = false;
        notifyListeners();
        return false;
      }

      await _firestore.collection('users').add({
        'username': username,
        'password': password, // **Note:** For production, hash passwords!
        'createdAt': FieldValue.serverTimestamp(),
      });

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }
}
