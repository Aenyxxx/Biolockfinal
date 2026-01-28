import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import 'dart:ui';

class AdminEnrollPage extends StatefulWidget {
  const AdminEnrollPage({super.key});

  @override
  State<AdminEnrollPage> createState() => _AdminEnrollPageState();
}

class _AdminEnrollPageState extends State<AdminEnrollPage> {
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool validateFields() {
    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();
    final username = _usernameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final confirmPassword = _confirmPasswordController.text.trim();

    if (firstName.isEmpty ||
        lastName.isEmpty ||
        username.isEmpty ||
        email.isEmpty ||
        password.isEmpty ||
        confirmPassword.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Please fill all fields')));
      return false;
    }

    if (password != confirmPassword) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Passwords do not match')));
      return false;
    }

    return true;
  }

  Future<void> saveUser() async {
    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();
    final username = _usernameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    //final adminEmail = FirebaseAuth.instance.currentUser!.email;

    try {
      // 1️⃣ Create new user
      UserCredential userCredential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // 2️⃣ Save extra info in Firestore
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userCredential.user!.uid)
          .set({
        'firstName': firstName,
        'lastName': lastName,
        'username': username,
        'email': email,
        'role': 'user',
        'active': true,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // 3️⃣ Ask admin for their password to sign back in
      /*String? adminPassword = await showDialog(
        context: context,
        builder: (context) {
          final _adminPasswordController = TextEditingController();
          return AlertDialog(
            title: const Text('Re-enter Admin Password'),
            content: TextField(
              controller: _adminPasswordController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Admin Password'),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context, null),
                  child: const Text('Cancel')),
              ElevatedButton(
                  onPressed: () =>
                      Navigator.pop(context, _adminPasswordController.text),
                  child: const Text('Confirm')),
            ],
          );
        },
      );

      if (adminPassword == null || adminPassword.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Admin password not entered. Please login again.')));
        return;
      }

      // 4️⃣ Sign back in as admin
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: adminEmail!,
        password: adminPassword,
      );*/

      // 5️⃣ Clear fields
      _firstNameController.clear();
      _lastNameController.clear();
      _usernameController.clear();
      _passwordController.clear();
      _confirmPasswordController.clear();

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('User enrolled successfully!')));
    } on FirebaseAuthException catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: ${e.message}')));
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<bool> showFingerprintDialog() async {
  bool result = false;

  // Helper function to show one scan
  Future<bool> showSingleScan(String scanType, String buttonText) async {
    bool scanComplete = false;
    Timer? timer;
    bool scanResult = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(builder: (context, setState) {
          if (timer == null) {
            timer = Timer(const Duration(seconds: 5), () {
              if (context.mounted) {
                setState(() {
                  scanComplete = true;
                });
                scanResult = true;
              }
            });
          }

          return Stack(
            children: [
              BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                child: Container(color: Colors.black.withOpacity(0.3)),
              ),
              Center(
                child: AlertDialog(
                  backgroundColor: const Color(0xFF165BF7),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Biometric Scan - $scanType',
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 20),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          color: scanComplete
                              ? Colors.green.withOpacity(0.5)
                              : Colors.white.withOpacity(0.3),
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: Icon(Icons.fingerprint, size: 50, color: Colors.white),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        scanComplete
                            ? 'Fingerprint captured successfully'
                            : 'Please place your thumb on the scanner',
                        style: const TextStyle(color: Colors.white70, fontSize: 14),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          scanComplete
                              ? 'Scan complete'
                              : 'Scanning in progress...',
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (scanComplete)
                        ElevatedButton(
                          onPressed: () {
                            timer?.cancel();
                            Navigator.pop(context);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blueAccent,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Text(buttonText),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
        });
      },
    );

    timer?.cancel();
    return scanResult;
  }

  // First scan: IN
  bool first = await showSingleScan("IN", "Continue");
  if (!first) return false;

  // Second scan: OUT
  bool second = await showSingleScan("OUT", "Done");
  if (!second) return false;

  result = true;
  return result;
}


  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: Container(
          width: 400,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.15),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Enroll New User',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),

              // First Name
              const Text('First Name', style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 4),
              TextField(
                controller: _firstNameController,
                decoration: InputDecoration(
                  hintText: 'Enter First Name',
                  prefixIcon: const Icon(Icons.person, color: Colors.white70),
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.1),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                  hintStyle: const TextStyle(color: Colors.white54),
                ),
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 16),

              // Last Name
              const Text('Last Name', style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 4),
              TextField(
                controller: _lastNameController,
                decoration: InputDecoration(
                  hintText: 'Enter Last Name',
                  prefixIcon: const Icon(Icons.person_outline, color: Colors.white70),
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.1),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                  hintStyle: const TextStyle(color: Colors.white54),
                ),
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 16),

              // Username
const Text('Username', style: TextStyle(color: Colors.white70)),
const SizedBox(height: 4),
TextField(
  controller: _usernameController,
  decoration: InputDecoration(
    hintText: 'Enter Username',
    prefixIcon: const Icon(Icons.person, color: Colors.white70),
    filled: true,
    fillColor: Colors.white.withOpacity(0.1),
    border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
    hintStyle: const TextStyle(color: Colors.white54),
  ),
  style: const TextStyle(color: Colors.white),
),
const SizedBox(height: 16),

// Email
const Text('Email', style: TextStyle(color: Colors.white70)),
const SizedBox(height: 4),
TextField(
  controller: _emailController,
  decoration: InputDecoration(
    hintText: 'Enter Email',
    prefixIcon: const Icon(Icons.email, color: Colors.white70),
    filled: true,
    fillColor: Colors.white.withOpacity(0.1),
    border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
    hintStyle: const TextStyle(color: Colors.white54),
  ),
  style: const TextStyle(color: Colors.white),
),
const SizedBox(height: 16),

              // Password
              const Text('Password', style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 4),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: InputDecoration(
                  hintText: 'Enter Password',
                  prefixIcon: const Icon(Icons.lock, color: Colors.white70),
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.1),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                  hintStyle: const TextStyle(color: Colors.white54),
                ),
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 16),

              // Confirm Password
              const Text('Confirm Password', style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 4),
              TextField(
                controller: _confirmPasswordController,
                obscureText: true,
                decoration: InputDecoration(
                  hintText: 'Re-enter Password',
                  prefixIcon: const Icon(Icons.lock_outline, color: Colors.white70),
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.1),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                  hintStyle: const TextStyle(color: Colors.white54),
                ),
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 16),

              // Submit button
              ElevatedButton(
                onPressed: () async {
                   // 1️⃣ Validate the input fields first
    bool valid = validateFields();
    if (!valid) return; // stop if validation fails

    // 2️⃣ Show the fingerprint dialog
    bool fingerprintSuccess = await showFingerprintDialog();
    if (!fingerprintSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Fingerprint scan failed')),
      );
      return;
    }
                  await saveUser();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueAccent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text(
                  'Enroll User',
                  style: TextStyle(fontSize: 16, color: Colors.white),
                ),
              ),

              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () {
                    // Debug scan trigger
                    showFingerprintDialog();
                  },
                  icon: const Icon(Icons.bug_report, color: Colors.white70),
                  label: const Text('Debug Scan', style: TextStyle(color: Colors.white70)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
