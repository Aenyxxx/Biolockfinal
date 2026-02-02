import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';


class EmployeeDashboardPage extends StatelessWidget {
  final TabController tabController; // Add this

  const EmployeeDashboardPage({super.key, required this.tabController});
  
final String uid = 'test_user_id';
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          StreamBuilder<DocumentSnapshot>(
  stream: FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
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
          _quickStatsCard(),
          const SizedBox(height: 16),
          _recentActivityCard(context),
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
            color: Colors.white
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


  // Quick Stats Card
Widget _quickStatsCard() {
  
  return _cardContainer(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Stats',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Flexible(
  fit: FlexFit.tight,
  child: StreamBuilder<QuerySnapshot>(
    stream: FirebaseFirestore.instance
        .collection('logs')
        .where('userId', isEqualTo: uid)
        .snapshots(), // fetch all logs for now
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
            Flexible(
               fit: FlexFit.tight, // <-- fill available horizontal space
              child: StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('system')
                    .doc('door')
                    .snapshots(),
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
  Widget _recentActivityCard(BuildContext context) {
  
  return _cardContainer(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Recent Activity',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
        ),
        const SizedBox(height: 12),

        // StreamBuilder to fetch the last 2 logs
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('logs')
              .where('userId', isEqualTo: uid)
              .orderBy('timestamp', descending: true)
              .limit(2)
              .snapshots(),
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
                            color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Action: ${action.toUpperCase()}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Time: $timeString',
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 12,
                        ),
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
              style: TextStyle(
                color: Colors.lightBlueAccent,
                fontWeight: FontWeight.w600,
              ),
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
  // ❌ Removed Expanded here
  return Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white.withOpacity(0.12),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      children: [
        Icon(icon, size: 28),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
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

  // 🔹 Activity Row
  /*Widget _activityItem(String title, String time) {
    return Row(
      children: [
        const Icon(Icons.history, size: 20, color: Colors.white70),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(
                time,
                style: const TextStyle(fontSize: 12, color: Colors.white70),
              ),
            ],
          ),
        ),
      ],
    );
  }*/
}
