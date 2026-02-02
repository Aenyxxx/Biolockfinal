import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
//import 'package:firebase_auth/firebase_auth.dart';

class EmployeeDoorControlPage extends StatefulWidget {
  const EmployeeDoorControlPage({super.key});

  @override
  State<EmployeeDoorControlPage> createState() => _EmployeeDoorControlPageState();
}

class _EmployeeDoorControlPageState extends State<EmployeeDoorControlPage> {
  bool isDoorOpen = false;
  String firstName = ''; // For real employee
  String lastName = '';
  String uid = 'test_user_id'; // Dummy UID for testing

  StreamSubscription<DocumentSnapshot>? _doorSubscription;

  final DocumentReference doorRef =
      FirebaseFirestore.instance.collection('system').doc('door');

  // Compute full name dynamically
  String get fullName {
    final name = '${firstName.trim()} ${lastName.trim()}'.trim();
    return name.isNotEmpty ? name : 'Employee';
  }

  @override
  void initState() {
    super.initState();

    // For test employee
    if (uid == 'test_user_id') {
      firstName = 'Test';
      lastName = 'User2';
    }

    // Listen to door state changes
    _listenDoorStatus();
  }

  void _listenDoorStatus() {
    _doorSubscription = doorRef.snapshots().listen(
      (snapshot) {
        if (!mounted || !snapshot.exists) return;
        setState(() {
          isDoorOpen = snapshot['isOpen'] ?? false;
        });
      },
      onError: (error) => debugPrint('Door listener error: $error'),
    );
  }

  Future<void> toggleDoor(bool open) async {
    try {
      await doorRef.set({'isOpen': open}, SetOptions(merge: true));

      if (!mounted) return;

      final now = DateTime.now();
      final monthYear = '${now.year}-${now.month.toString().padLeft(2, '0')}';
      final day = now.day.toString().padLeft(2, '0');

      await FirebaseFirestore.instance.collection('logs').add({
        'userId': uid,
        'fullName': fullName, // use computed name
        'action': open ? 'open' : 'close',
        'timestamp': now,
        'month': monthYear,
        'day': day,
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update door: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    _doorSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Welcome Card
          Container(
            padding: const EdgeInsets.all(20),
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: Colors.blueAccent.withOpacity(0.2),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome, $fullName!',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'You can now control the door below.',
                  style: TextStyle(color: Colors.white70, fontSize: 16),
                ),
              ],
            ),
          ),

          // Door Control Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Text(
                  'Door Control',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: isDoorOpen
                        ? Colors.green.withOpacity(0.2)
                        : Colors.red.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isDoorOpen ? Icons.door_back_door : Icons.door_front_door,
                    size: 60,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Status: ${isDoorOpen ? 'Open' : 'Closed'}',
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => toggleDoor(true),
                      icon: const Icon(Icons.open_in_new),
                      label: const Text('Open'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () => toggleDoor(false),
                      icon: const Icon(Icons.close),
                      label: const Text('Close'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
