import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class EmployeeDashboardPage extends StatelessWidget {
  final TabController tabController;

  const EmployeeDashboardPage({super.key, required this.tabController});

  @override
  Widget build(BuildContext context) {
    // ✅ Get the logged-in user's UID
    final String uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Welcome Card
          StreamBuilder<DocumentSnapshot>(
            stream: uid.isNotEmpty
                ? FirebaseFirestore.instance.collection('users').doc(uid).snapshots()
                : const Stream.empty(),
            builder: (context, snapshot) {
              String fullName = 'User';
              if (snapshot.hasData && snapshot.data!.exists) {
                final data = snapshot.data!.data() as Map<String, dynamic>;
                final firstName = data['firstName'] ?? '';
                final lastName = data['lastName'] ?? '';
                fullName = '$firstName $lastName';
              }
              return _welcomeCard(fullName);
            },
          ),
          const SizedBox(height: 16),

          // Quick Stats
          _quickStatsCard(uid),

          const SizedBox(height: 16),

          // Recent Activity
          _recentActivityCard(context, uid),
        ],
      ),
    );
  }

  // 1️⃣ Welcome Card
  Widget _welcomeCard(String fullName) {
    return _cardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Welcome $fullName',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Here’s a quick overview of your door access today.',
            style: TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }

  // 2️⃣ Quick Stats Card
  Widget _quickStatsCard(String uid) {
    return _cardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Quick Stats',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              // Today's Access Count
              Flexible(
                fit: FlexFit.tight,
                child: StreamBuilder<QuerySnapshot>(
                  stream: uid.isNotEmpty
                      ? FirebaseFirestore.instance
                          .collection('logs')
                          .where('userId', isEqualTo: uid)
                          .snapshots()
                      : const Stream.empty(),
                  builder: (context, snapshot) {
                    int count = 0;
                    if (snapshot.hasData) {
                      final today = DateTime.now();
                      count = snapshot.data!.docs.where((doc) {
                        final data = doc.data() as Map<String, dynamic>;
                        final ts = data['timestamp'] as Timestamp?;
                        if (ts == null) return false;
                        final logDate = ts.toDate();
                        return logDate.year == today.year &&
                            logDate.month == today.month &&
                            logDate.day == today.day;
                      }).length;
                    }

                    return _statItem(
                      title: "Today's Access",
                      value: count.toString(),
                      icon: Icons.door_front_door,
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),

              // Current Door Status
              Flexible(
                fit: FlexFit.tight,
                child: StreamBuilder<DocumentSnapshot>(
                  stream: FirebaseFirestore.instance.collection('system').doc('door').snapshots(),
                  builder: (context, snapshot) {
                    String status = 'Unknown';
                    Color statusColor = Colors.white;
                    bool isOpen = false;

                    if (snapshot.hasData && snapshot.data!.exists) {
                      final data = snapshot.data!.data() as Map<String, dynamic>;
                      isOpen = data['isOpen'] ?? false;
                      status = isOpen ? 'OPEN' : 'CLOSED';
                      statusColor = isOpen ? Colors.greenAccent : Colors.redAccent;
                    }

                    return _statItem(
                      title: 'Door Status',
                      value: status,
                      icon: isOpen ? Icons.lock_open : Icons.lock,
                      valueColor: statusColor,
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 3️⃣ Recent Activity Card
  Widget _recentActivityCard(BuildContext context, String uid) {
    return _cardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Recent Activity',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const SizedBox(height: 12),

          StreamBuilder<QuerySnapshot>(
            stream: uid.isNotEmpty
                ? FirebaseFirestore.instance
                    .collection('logs')
                    .where('userId', isEqualTo: uid)
                    .orderBy('timestamp', descending: true)
                    .limit(2)
                    .snapshots()
                : const Stream.empty(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Text(
                  'No recent activity.',
                  style: TextStyle(color: Colors.white70),
                );
              }

              final logs = snapshot.data!.docs;

              return Column(
                children: logs.map((log) {
                  final data = log.data() as Map<String, dynamic>;
                  final fullName = data['fullName'] ?? 'Unknown';
                  final action = data['action'] ?? 'unknown';
                  final timestamp = data['timestamp'] as Timestamp?;
                  final timeString = timestamp != null
                      ? DateFormat('hh:mm a').format(timestamp.toDate())
                      : 'No timestamp';

                  return Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fullName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Action: ${action.toUpperCase()}',
                          style: const TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Time: $timeString',
                          style: const TextStyle(color: Colors.white54, fontSize: 12),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              );
            },
          ),

          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: GestureDetector(
              onTap: () {
                tabController.index = 2; // Activity Log tab
              },
              child: const Text(
                'View all activity →',
                style: TextStyle(color: Colors.lightBlueAccent, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 🔹 Reusable Card Container
  Widget _cardContainer({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }

  // 🔹 Stat Item (used inside Quick Stats)
  Widget _statItem({
    required String title,
    required String value,
    required IconData icon,
    Color valueColor = Colors.white,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(icon, size: 28, color: Colors.white),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: valueColor),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(fontSize: 12, color: Colors.white70),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
