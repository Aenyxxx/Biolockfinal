import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'dart:async';
import '../../main.dart'; // adjust the relative path to where main.dart is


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
  final _adminPasswordController = TextEditingController();
  final String DeviceID = "08F3B4F4E9D4";


  String fingerprintStatus = "not_enrolled";
  int? enrolledInID;
  int? enrolledOutID;
  String enrollMode = "FINGERPRINT"; // current mode
  int secondFingerScanCount = 0;
  String activeSensorMode = ""; // IN / OUT (from ESP32)

  bool isMatching = true; // default: matching fingerprints for door control
  bool isEnrolling = false;
  int adminAttempts = 0;

  StreamSubscription<DatabaseEvent>? responseSub;
  int? currentRequestId;

    // ================= INIT STATE =================
  @override
  void initState() {
    super.initState();

    // Add listeners so UI updates when text changes
    _firstNameController.addListener(() => setState(() {}));
    _lastNameController.addListener(() => setState(() {}));
    _usernameController.addListener(() => setState(() {}));
    _emailController.addListener(() => setState(() {}));
    _passwordController.addListener(() => setState(() {}));
    _confirmPasswordController.addListener(() => setState(() {}));
  }


  void resetEnrollmentFlow() {
    setState(() {
      enrolledInID = null;
      enrolledOutID = null;
      fingerprintStatus = "not_enrolled";
      enrollMode = "IN";
      isMatching = true;
      activeSensorMode = "";
    });
  }

  // ================= START IN/OUT ENROLLMENT =================
  Future<void> startEnrollment(String mode) async {
    if (isEnrolling) return;

    setState(() {
      enrollMode = mode;
      fingerprintStatus = "waiting";
      secondFingerScanCount = 0;
      activeSensorMode = "";
      isEnrolling = true;
      isMatching = false;
    });

    // Generate requestId BEFORE sending request
    currentRequestId = DateTime.now().millisecondsSinceEpoch;

    final requestRef = realtimeDB.ref("fingerprintRequests/$DeviceID");
    final responseRef = realtimeDB.ref("fingerprintResponses/$DeviceID");

    // Cancel any previous listener
    responseSub?.cancel();

    // Listen to fingerprintResponses
    responseSub = responseRef.onValue.listen((event) {
      final dataRaw = event.snapshot.value;

      if (dataRaw == null) return;

      final data = Map<String, dynamic>.from(
        (dataRaw as Map).map((key, value) => MapEntry(key.toString(), value)),
      );

      final int responseRequestId = data["requestId"] ?? 0;
          // 🔍 DEBUG LOG 2: Compare request IDs
      print("CURRENT REQUEST ID: $currentRequestId");
      print("RESPONSE REQUEST ID: $responseRequestId");

    // Ignore old responses
      if (responseRequestId != currentRequestId) {
        print("❌ IGNORED: Request ID mismatch");
        return;
      }

      print("✅ MATCHED RESPONSE");

      final String status = data["status"] ?? "";
      final String sensor = data["sensor"] ?? "";
      final int scanCount = data["scanCount"] ?? 0;

      if (status.isEmpty) return;

      if (!mounted) return;

      // Update UI
      setState(() {
        fingerprintStatus = status;
        activeSensorMode = sensor;
        secondFingerScanCount = scanCount;
      });

      // Success
      if (status == "success") {
        if (!isEnrolling) return;

        final int id = data["fingerID"] ?? 0;

        setState(() {
          if (sensor == "IN") enrolledInID = id;
          if (sensor == "OUT") enrolledOutID = id;
          isEnrolling = false;
        });

        currentRequestId = null; // reset requestId for next enrollment
        Future.delayed(Duration(milliseconds: 500), () {
          responseSub?.cancel();
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("$sensor fingerprint enrolled successfully!"),
            backgroundColor: Colors.green,
          ),
        );
      }

      // Fail states
      if (status == "failed" || status == "sensor_error" || status == "timeout") {
        setState(() {
          isEnrolling = false;
        });

        responseSub?.cancel();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              status == "sensor_error"
                  ? "$sensor sensor error"
                  : status == "timeout"
                      ? "$sensor enrollment timeout"
                      : "$sensor enrollment failed",
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    });

    // Send enrollment request to RTDB
    await requestRef.set({
      "action": "enroll",
      "mode": enrollMode,
      "requestId": currentRequestId,
      if (enrollMode == "OUT" && enrolledInID != null)
        "fingerID": enrolledInID,
    });

    // Timeout after 90 seconds
    Future.delayed(const Duration(seconds: 90), () {
      if (!mounted || !isEnrolling) return;

      setState(() {
        isEnrolling = false;
        fingerprintStatus = "timeout";
      });

      responseSub?.cancel();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Enrollment timed out. Try again."),
          backgroundColor: Colors.red,
        ),
      );
    });
  }

  // ================= VALIDATION =================
  bool validateFields() {

    if (_firstNameController.text.isEmpty ||
        _lastNameController.text.isEmpty ||
        _usernameController.text.isEmpty ||
        _emailController.text.isEmpty ||
        _passwordController.text.isEmpty ||
        _confirmPasswordController.text.isEmpty) {

      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please fill all fields')));
      return false;
    }

    if (_passwordController.text != _confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Passwords do not match')));
      return false;
    }

    return true;
  }
  bool get canCreateUser {
  return enrolledInID != null &&
         enrolledOutID != null &&
         _firstNameController.text.isNotEmpty &&
         _lastNameController.text.isNotEmpty &&
         _usernameController.text.isNotEmpty &&
         _emailController.text.isNotEmpty &&
         _passwordController.text.isNotEmpty &&
         _confirmPasswordController.text.isNotEmpty &&
         _passwordController.text == _confirmPasswordController.text;
  }

  // ================= SAVE USER =================
  Future<void> saveUser() async {
    if (enrolledInID == null || enrolledOutID == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Fingerprint enrollment required."),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (!validateFields()) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      // ✅ Create the user in Firebase Auth
      UserCredential newUser = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      final String uid = newUser.user!.uid;
      final String fullName =
          "${_firstNameController.text.trim()} ${_lastNameController.text.trim()}";

      // ✅ Save user data in Realtime Database
      await FirebaseDatabase.instance.ref("users/$uid").set({
        "firstName": _firstNameController.text.trim(),
        "lastName": _lastNameController.text.trim(),
        "username": _usernameController.text.trim(),
        "email": _emailController.text.trim(),
        "role": "user",
        "active": true,
        "createdAt": ServerValue.timestamp,
        "fingerprint": {
          "inID": enrolledInID,
          "outID": enrolledOutID,
          "enrolledAt": ServerValue.timestamp,
        }
      });

      // ✅ Save fingerprint mapping separately for quick logging
      await FirebaseDatabase.instance
          .ref("fingerprintUsers/$DeviceID/$enrolledInID")
          .set({
        "fullName": fullName,
        "userId": uid,
      });

      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("User created successfully."),
          backgroundColor: Colors.green,
        ),
      );

      await verifyAdminPassword();
      // ✅ RESET EVERYTHING HERE INSTEAD
      resetEnrollmentFlow();
      resetForm();

    } catch (e) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }
  }
  
  void resetForm() {
    setState(() {
      fingerprintStatus = "not_enrolled";
    });

    _firstNameController.clear();
    _lastNameController.clear();
    _usernameController.clear();
    _emailController.clear();
    _passwordController.clear();
    _confirmPasswordController.clear();
  }

  // ================= ADMIN PASSWORD VERIFICATION =================
  Future<void> verifyAdminPassword() async {

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    await Future.delayed(const Duration(seconds: 1));
    Navigator.pop(context);

    _adminPasswordController.clear();

    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              title: const Text("Admin Verification Required"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text("Enter admin password to continue."),
                  const SizedBox(height: 15),
                  TextField(
                    controller: _adminPasswordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: "Admin Password",
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "Attempts left: ${3 - adminAttempts}",
                    style: const TextStyle(color: Colors.red),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () async {
                    await FirebaseAuth.instance.signOut();
                    if (mounted) {
                      Navigator.of(context)
                          .popUntil((route) => route.isFirst);
                    }
                  },
                  child: const Text("Cancel / Logout"),
                ),
                ElevatedButton(
                  onPressed: () async {
                    try {
                      User? admin = FirebaseAuth.instance.currentUser;

                      AuthCredential credential =
                          EmailAuthProvider.credential(
                        email: admin!.email!,
                        password: _adminPasswordController.text.trim(),
                      );

                      await admin.reauthenticateWithCredential(credential);

                      adminAttempts = 0;

                      if (mounted) Navigator.pop(context);

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("Admin Verified."),
                          backgroundColor: Colors.green,
                        ),
                      );

                    } catch (e) {
                      adminAttempts++;
                      setDialogState(() {});

                      if (adminAttempts >= 3) {
                        await FirebaseAuth.instance.signOut();
                        if (mounted) {
                          Navigator.of(context)
                              .popUntil((route) => route.isFirst);
                        }
                      }
                    }
                  },
                  child: const Text("Confirm"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ================= FINGERPRINT STATUS CARD =================
  Widget fingerprintCard() {
    Color color;
    String message;

    // Show scan progress if available
    String scanProgress = "";
    if (fingerprintStatus == "place_finger_again") {
      scanProgress = " (scan $secondFingerScanCount of 4)";
    }

    switch (fingerprintStatus) {

      case "waiting":
        color = Colors.orange;
        message = "Preparing $enrollMode scanner...";
        break;

      case "place_finger_in":
        color = Colors.blue;
        message = "Place finger on IN sensor and HOLD";
        break;

      case "place_finger_out":
        color = Colors.purple;
        message = "Place finger on OUT sensor and HOLD";
        break;

      case "finger_detected":
        color = Colors.teal;
        message = "Finger detected. Hold still...";
        break;

      case "processing":
        color = Colors.cyan;
        message = "Processing fingerprint...";
        break;

      case "remove_finger":
        color = Colors.deepOrange;
        message = "Remove your finger";
        break;

      case "place_finger_again":
        color = Colors.indigo;
        message = "Place SAME finger again and HOLD (scan $secondFingerScanCount / 4)";
        break;

      case "success":
        color = Colors.green;
        message = "$activeSensorMode fingerprint enrolled successfully";
        break;

      case "failed":
        color = Colors.red;
        message = "$activeSensorMode enrollment failed";
        break;

      case "timeout":
        color = Colors.red;
        message = "$activeSensorMode enrollment timeout";
        break;

      case "sensor_error":
        color = Colors.red;
        message = "$activeSensorMode sensor not detected";
        break;

      case "busy":
        color = Colors.orange;
        message = "Device is busy. Try again";
        break;

      case "error_no_in_id":
        color = Colors.red;
        message = "Enroll IN fingerprint first";
        break;

      default:
        color = Colors.grey;
        message = "Ready to enroll ($enrollMode)";
    }

    return Card(
      color: color.withOpacity(0.15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.fingerprint, color: color, size: 40),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message,
                    style: TextStyle(color: color, fontWeight: FontWeight.bold),
                  ),
                  if (scanProgress.isNotEmpty)
                    Text(scanProgress, style: TextStyle(color: color)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================= UI =================
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: Container(
          width: 400,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            // Glass effect like your login page
            color: Colors.white.withOpacity(0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withOpacity(0.2),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                "Enroll New User",
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 1,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 25),

              fingerprintCard(),

              const SizedBox(height: 20),

            Row(
              children: [
                /// 🔵 ENROLL IN
                Expanded(
                  child: ElevatedButton(
                    onPressed: isEnrolling ? null : () => startEnrollment("IN"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isEnrolling
                          ? Colors.grey.withOpacity(0.5)
                          : const Color(0xFF4CAF50), // green for IN
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      "ENROLL IN",
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),

                const SizedBox(width: 12),

                /// 🔴 ENROLL OUT
                Expanded(
                  child: ElevatedButton(
                    onPressed: (isEnrolling || enrolledInID == null || enrolledOutID != null)
                        ? null
                        : () => startEnrollment("OUT"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: (isEnrolling || enrolledInID == null)
                          ? Colors.grey.withOpacity(0.5)
                          : const Color(0xFFE53935), // red for OUT
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      "ENROLL OUT",
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),

              const SizedBox(height: 25),

              buildField("First Name", _firstNameController),
              buildField("Last Name", _lastNameController),
              buildField("Username", _usernameController),
              buildField("Email", _emailController),
              buildField("Password", _passwordController, obscure: true),
              buildField("Confirm Password", _confirmPasswordController, obscure: true),

              const SizedBox(height: 25),

              /// 🔵 CREATE USER BUTTON
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: canCreateUser
                      ? const Color(0xFF6B78EC)  // active color
                      : Colors.grey.withOpacity(0.4), // disabled color
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: canCreateUser ? saveUser : null,
                child: const Text(
                  "Create User",
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),  
            ],
          ),
        ),
      ),
    );
  }


  Widget buildField(
    String label,
    TextEditingController controller, {
    bool obscure = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: TextField(
        controller: controller,
        obscureText: obscure,
        style: const TextStyle(
          color: Colors.white, // ✅ input text color
          fontSize: 14,
        ),
        cursorColor: const Color(0xFF6B78EC), // ✅ blue cursor
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(
            color: Colors.white.withOpacity(0.7), // ✅ soft white label
          ),
          filled: true,
          fillColor: Colors.white.withOpacity(0.05), // ✅ glass fill
          contentPadding: const EdgeInsets.symmetric(
            vertical: 18,
            horizontal: 20,
          ),

          // ✅ Normal border (white)
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: BorderSide(
              color: Colors.white.withOpacity(0.3),
              width: 1.2,
            ),
          ),

          // ✅ Focused border (blue accent)
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: const BorderSide(
              color: Color(0xFF6B78EC),
              width: 2,
            ),
          ),

          // ✅ Error border (if you add validation later)
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: const BorderSide(
              color: Colors.red,
              width: 1.5,
            ),
          ),

          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: const BorderSide(
              color: Colors.red,
              width: 2,
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    responseSub?.cancel();
    _adminPasswordController.dispose();
    super.dispose();
  }
}
