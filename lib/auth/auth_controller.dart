import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class AuthController extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseDatabase _rtdb = FirebaseDatabase.instance;

  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;

  Map<String, dynamic>? _currentUser;
  Map<String, dynamic>? get currentUser => _currentUser;

  Future<String?> login({
    required String usernameOrEmail,
    required String password,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final input = usernameOrEmail.trim().toLowerCase();

      // 🔥 1. GET USERS SAFELY
      final usersSnap = await _rtdb.ref("users").get();

      if (!usersSnap.exists || usersSnap.value == null) {
        throw "No users found in database";
      }

      final usersRaw = usersSnap.value;

      if (usersRaw is! Map) {
        throw "Invalid users data format";
      }

      final Map<String, dynamic> users =
          Map<String, dynamic>.from(usersRaw);

      Map<String, dynamic>? matchedUser;
      String? matchedUid;

      // 🔥 2. FIND USER (USERNAME OR EMAIL)
      users.forEach((key, value) {
        if (value is Map) {
          final user = Map<String, dynamic>.from(value);

          final dbEmail =
              (user['email'] ?? '').toString().toLowerCase();
          final dbUsername =
              (user['username'] ?? '').toString().toLowerCase();

          if (input == dbEmail || input == dbUsername) {
            matchedUser = user;
            matchedUid = user['uid'] ?? key;
          }
        }
      });

      if (matchedUser == null || matchedUid == null) {
        throw "Username or email not found";
      }

      // 🔥 3. CHECK ACTIVE
      if (matchedUser!['active'] != true) {
        throw "Account is inactive";
      }

      // 🔥 4. GET EMAIL (STRICT)
      final email = matchedUser!['email'];

      if (email == null || email.toString().isEmpty) {
        throw "User email is missing";
      }

      // 🔥 5. FIREBASE AUTH LOGIN
      try {
        await _auth.signInWithEmailAndPassword(
          email: email.toString(),
          password: password,
        );
      } on FirebaseAuthException catch (e) {
        if (e.code == 'user-not-found') {
          throw "User not found in authentication";
        } else if (e.code == 'wrong-password') {
          throw "Incorrect password";
        } else {
          throw "Authentication failed (${e.code})";
        }
      }

      // 🔥 6. CHECK FINGERPRINT (FIXED BASED ON YOUR STRUCTURE)
      final fingerprintData = matchedUser!['fingerprint'];

      bool isEnrolled = false;

      if (fingerprintData != null && fingerprintData is Map) {
        final inID = fingerprintData['inID'];
        final outID = fingerprintData['outID'];

        if (inID != null && outID != null) {
          isEnrolled = true;
        }
      }

      if (!isEnrolled) {
        _isLoading = false;
        notifyListeners();
        return "not_enrolled";
      }

      // 🔥 7. STORE USER (SAFE)
      _currentUser = {
        ...matchedUser!,
        "uid": matchedUid,
      };

      _isLoading = false;
      notifyListeners();

      return matchedUser!['role']?.toString() ?? 'user';

    } catch (e) {
      _error = e.toString().replaceAll("Exception: ", "");
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  String getFullName() {
    if (_currentUser == null) return 'User';
    return _currentUser!['fullName'] ?? _currentUser!['username'] ?? 'User';
  }

  Future<void> logout() async {
    await _auth.signOut();
    _currentUser = null;
    notifyListeners();
  }
}