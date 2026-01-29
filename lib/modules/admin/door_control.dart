import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AdminControlDoorPage extends StatefulWidget {
  const AdminControlDoorPage({super.key});

  @override
  State<AdminControlDoorPage> createState() => _AdminControlDoorPageState();
}

class _AdminControlDoorPageState extends State<AdminControlDoorPage> {
  bool isDoorOpen = false;

  String fullName = 'Loading...';
  String uid = '';

  StreamSubscription<DocumentSnapshot>? _doorSubscription;

  final DocumentReference doorRef =
      FirebaseFirestore.instance.collection('system').doc('door');

  @override
  void initState() {
    super.initState();
    _loadCurrentUser();
    _listenDoorStatus();
  }

  /// 👤 Load logged-in user from Firestore
  Future<void> _loadCurrentUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    uid = user.uid;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get();

    if (!doc.exists) return;

    final data = doc.data()!;

    setState(() {
      fullName = data['fullName'] ??
          '${data['firstName'] ?? ''} ${data['lastName'] ?? ''}'.trim();
    });
  }

  /// 🔄 Listen to door changes
  void _listenDoorStatus() {
    _doorSubscription = doorRef.snapshots().listen(
      (snapshot) {
        if (!mounted || !snapshot.exists) return;
        setState(() {
          isDoorOpen = snapshot['isOpen'] ?? false;
        });
      },
      onError: (e) => debugPrint('Door listener error: $e'),
    );
  }

  /// 🚪 Toggle door + log
  Future<void> toggleDoor(bool open) async {
    try {
      await doorRef.set({'isOpen': open}, SetOptions(merge: true));

      if (!mounted) return;

      await FirebaseFirestore.instance.collection('logs').add({
        'userId': uid,
        'fullName': fullName,
        'action': open ? 'open' : 'close',
        'timestamp': FieldValue.serverTimestamp(),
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
                    isDoorOpen
                        ? Icons.door_back_door
                        : Icons.door_front_door,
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
