import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthController extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;

  Map<String, dynamic>? _currentUser;
  Map<String, dynamic>? get currentUser => _currentUser;

  /// 🔐 LOGIN using USERNAME or EMAIL + PASSWORD
  Future<String?> login({
    required String usernameOrEmail,
    required String password,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      String email = usernameOrEmail;

      // If input is NOT an email, find email via username
      if (!usernameOrEmail.contains("@")) {
        final snap = await _firestore
            .collection("users")
            .where("username", isEqualTo: usernameOrEmail)
            .limit(1)
            .get();

        if (snap.docs.isEmpty) {
          throw "Username not found";
        }

        email = snap.docs.first["email"];
      }

      // Firebase Auth login
      final cred = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Load Firestore profile
      final doc = await _firestore
          .collection("users")
          .doc(cred.user!.uid)
          .get();

      if (!doc.exists) throw "User profile missing";

      _currentUser = doc.data()!;
      final role = _currentUser!['role'];

      _isLoading = false;
      notifyListeners();
      return role; // admin or user
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  /// 📝 REGISTER
  Future<bool> register({
    required String email,
    required String password,
    required String username,
    String role = "user",
    String? fullName,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      await _firestore.collection("users").doc(cred.user!.uid).set({
        "email": email,
        "username": username,
        "fullName": fullName ?? username,
        "role": role,
        "active": true,
        "createdAt": FieldValue.serverTimestamp(),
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

  /// 👤 Load current user on app start
  Future<void> loadCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final doc = await _firestore.collection("users").doc(user.uid).get();
    if (doc.exists) {
      _currentUser = doc.data();
      notifyListeners();
    }
  }

  /// 🚪 Logout
  Future<void> logout() async {
    await _auth.signOut();
    _currentUser = null;
    notifyListeners();
  }

  String getFullName() {
    if (_currentUser == null) return 'User';
    return _currentUser!['fullName'] ?? _currentUser!['username'] ?? 'User';
  }
}
