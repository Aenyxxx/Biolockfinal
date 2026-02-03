import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import 'dart:ui';
import '../../auth/login_screen.dart';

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

  bool _loading = false; // ✅ track loading state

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
  if (!mounted) return;

  final firstName = _firstNameController.text.trim();
  final lastName = _lastNameController.text.trim();
  final username = _usernameController.text.trim();
  final email = _emailController.text.trim();
  final password = _passwordController.text.trim();

  final adminEmail = FirebaseAuth.instance.currentUser?.email;
  if (adminEmail == null) return;

  // Show loading modal
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => const Center(
      child: CircularProgressIndicator(color: Colors.white),
    ),
  );

  try {
    // 1️⃣ Create new user
    UserCredential newUser = await FirebaseAuth.instance
        .createUserWithEmailAndPassword(email: email, password: password);

    // 2️⃣ Save extra info in Firestore
    await FirebaseFirestore.instance
        .collection('users')
        .doc(newUser.user!.uid)
        .set({
      'firstName': firstName,
      'lastName': lastName,
      'username': username,
      'email': email,
      'role': 'user',
      'active': true,
      'createdAt': FieldValue.serverTimestamp(),
    });

    if (!mounted) return;

    // 3️⃣ Show admin password dialog (already signs in admin)
    bool adminSuccess = await showAdminPasswordDialog(adminEmail);

    if (!adminSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:
              Text('Admin password not verified. Please login manually.')));
      return;
    }

    // 4️⃣ Clear fields
    setState(() {
      _firstNameController.clear();
      _lastNameController.clear();
      _usernameController.clear();
      _emailController.clear();
      _passwordController.clear();
      _confirmPasswordController.clear();
    });

    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('User enrolled successfully! Admin still logged in.')));
  } on FirebaseAuthException catch (e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Error: ${e.message}')));
  } catch (e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Error: $e')));
  } finally {
    if (mounted) Navigator.of(context, rootNavigator: true).pop();
  }
}




  // ======================== Admin password dialog ========================
  Future<bool> showAdminPasswordDialog(String adminEmail) async {
  bool success = false;

  while (!success) {
    String? adminPassword = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        final controller = TextEditingController();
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
                    borderRadius: BorderRadius.circular(20)),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Re-enter Admin Password',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 20),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12)),
                      child: TextField(
                        controller: controller,
                        obscureText: true,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          hintText: 'Enter Admin Password',
                          hintStyle: TextStyle(color: Colors.white70),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        ElevatedButton(
                          onPressed: () async {
                            if (!mounted) return;

                            // Close dialog
                            Navigator.of(context, rootNavigator: true).pop();

                            // Sign out admin
                            await FirebaseAuth.instance.signOut();

                            // Navigate to login
                            if (!mounted) return;
                            Navigator.of(context).pushAndRemoveUntil(
                              MaterialPageRoute(builder: (_) => const LoginPage()),
                              (route) => false,
                            );
                          },
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.redAccent,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                              padding: const EdgeInsets.symmetric(
                                  vertical: 12, horizontal: 24)),
                          child: const Text(
                            'Cancel / Logout',
                            style: TextStyle(
                                color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        ),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.of(context, rootNavigator: true)
                                .pop(controller.text);
                          },
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blueAccent,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                              padding: const EdgeInsets.symmetric(
                                  vertical: 12, horizontal: 24)),
                          child: const Text(
                            'Confirm',
                            style: TextStyle(
                                color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );

    // User canceled
    if (adminPassword == null) return false;

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: adminEmail, password: adminPassword);
      success = true; // correct password, exit loop
    } on FirebaseAuthException {
      // wrong password, show a snackbar and loop again
      if (!mounted) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Incorrect password, try again.')),
      );
    }
  }

  return success;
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
    return Stack(
      children: [
        SingleChildScrollView(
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
                      bool valid = validateFields();
                      if (!valid) return;

                      // Show fingerprint dialog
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
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30)),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text(
                      'Enroll User',
                      style: TextStyle(fontSize: 16, color: Colors.white),
                    ),
                  ),
                  ElevatedButton(
  onPressed: () async {
    final adminEmail = FirebaseAuth.instance.currentUser?.email;
    if (adminEmail == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No admin is currently logged in')),
      );
      return;
    }

    // Call the dialog
    bool success = await showAdminPasswordDialog(adminEmail);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Admin password verified!')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Admin password verification cancelled.')),
      );
    }
  },
  style: ElevatedButton.styleFrom(
    backgroundColor: Colors.greenAccent,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
  ),
  child: const Text('Test Admin Password Dialog'),
)
                ],
              ),
            ),
          ),
        ),
        if (_loading) // ✅ modal overlay
          Positioned.fill(
            child: AbsorbPointer(
              absorbing: true,
              child: Container(
                color: Colors.black.withOpacity(0.4),
                child: const Center(
                  child: CircularProgressIndicator(
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
