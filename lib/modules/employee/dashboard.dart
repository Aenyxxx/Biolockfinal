import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class EmployeeDashboardPage extends StatelessWidget {
  final TabController tabController;

  const EmployeeDashboardPage({super.key, required this.tabController});

  @override
  Widget build(BuildContext context) {
    final String uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // ✅ Welcome Card (RTDB)
          StreamBuilder<DatabaseEvent>(
            stream: uid.isNotEmpty
                ? FirebaseDatabase.instance.ref("users/$uid").onValue
                : const Stream.empty(),
            builder: (context, snapshot) {
              String fullName = 'User';

              if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
                final data = Map<String, dynamic>.from(
                    snapshot.data!.snapshot.value as Map);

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

  // 🔹 Welcome Card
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

  // 🔹 Quick Stats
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
              // ✅ TODAY'S ACCESS (FIXED)
              Flexible(
                fit: FlexFit.tight,
                child: StreamBuilder<DatabaseEvent>(
                  stream: uid.isNotEmpty
                      ? FirebaseDatabase.instance
                          .ref("doorLogs/08F3B4F4E9D4")
                          .onValue
                      : const Stream.empty(),
                  builder: (context, snapshot) {
                    int count = 0;

                    if (snapshot.hasData &&
                        snapshot.data!.snapshot.value != null) {
                      final raw =
                          Map<String, dynamic>.from(snapshot.data!.snapshot.value as Map);

                      raw.forEach((key, value) {
                        if (value is Map) {
                          final log = Map<String, dynamic>.from(value);

                          if (log['userId'] != uid) return;

                          final ts = log['timestamp'];
                          if (ts == null) return;

                          final date = DateTime.fromMillisecondsSinceEpoch(ts * 1000);
                          final today = DateTime.now();

                          if (date.year == today.year &&
                              date.month == today.month &&
                              date.day == today.day) {
                            count++;
                          }
                        }
                      });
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

              // ✅ DOOR STATUS (FIXED)
              Flexible(
                fit: FlexFit.tight,
                child: StreamBuilder<DatabaseEvent>(
                  stream: FirebaseDatabase.instance
                      .ref("doorStatus/08F3B4F4E9D4")
                      .onValue,
                  builder: (context, snapshot) {
                    String status = 'Unknown';
                    Color statusColor = Colors.white;
                    bool isOpen = false;

                    if (snapshot.hasData &&
                        snapshot.data!.snapshot.value != null) {
                      final value = snapshot.data!.snapshot.value.toString();

                      isOpen = value == "OPEN";
                      status = isOpen ? 'OPEN' : 'CLOSED';
                      statusColor =
                          isOpen ? Colors.greenAccent : Colors.redAccent;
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

  // 🔹 Recent Activity
  Widget _recentActivityCard(BuildContext context, String uid) {
    return _cardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Recent Activity',
            style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const SizedBox(height: 12),

          StreamBuilder<DatabaseEvent>(
            stream: uid.isNotEmpty
                ? FirebaseDatabase.instance
                    .ref("doorLogs/08F3B4F4E9D4")
                    .onValue
                : const Stream.empty(),
            builder: (context, snapshot) {
              if (!snapshot.hasData ||
                  snapshot.data!.snapshot.value == null) {
                return const Text(
                  'No recent activity.',
                  style: TextStyle(color: Colors.white70),
                );
              }

              final raw =
                  Map<String, dynamic>.from(snapshot.data!.snapshot.value as Map);

              List<Map<String, dynamic>> logs = [];

              raw.forEach((key, value) {
                if (value is Map) {
                  final log = Map<String, dynamic>.from(value);

                  if (log['userId'] != uid) return;

                  logs.add(log);
                }
              });

              // Sort latest first
              logs.sort((a, b) =>
                  (b['timestamp'] ?? 0).compareTo(a['timestamp'] ?? 0));

              logs = logs.take(2).toList();

              if (logs.isEmpty) {
                return const Text(
                  'No recent activity.',
                  style: TextStyle(color: Colors.white70),
                );
              }

              return Column(
                children: logs.map((data) {
                  final fullName = data['fullName'] ?? 'Unknown';
                  final action = data['action'] ?? 'unknown';

                  final ts = data['timestamp'];
                  final timeString = ts != null
                      ? DateFormat('hh:mm a').format(
                          DateTime.fromMillisecondsSinceEpoch(ts * 1000))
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
                          'Action: ${action.toString().toUpperCase()}',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 13),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Time: $timeString',
                          style: const TextStyle(
                              color: Colors.white54, fontSize: 12),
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
                tabController.index = 2;
              },
              child: const Text(
                'View all activity →',
                style: TextStyle(
                    color: Colors.lightBlueAccent,
                    fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 🔹 Card Container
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

  // 🔹 Stat Item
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
            style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: valueColor),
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