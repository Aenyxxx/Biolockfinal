import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class EmployeeLogPage extends StatefulWidget {
  const EmployeeLogPage({super.key});

  @override
  State<EmployeeLogPage> createState() => _EmployeeLogPageState();
}

class _EmployeeLogPageState extends State<EmployeeLogPage> {
  String? uid;

  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void initState() {
    super.initState();
    _loadCurrentUser();
  }

  /// 👤 Load the currently logged-in user UID
  Future<void> _loadCurrentUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() {
      uid = user.uid;
    });
  }

  Stream<QuerySnapshot> _getLogStream() {
    if (uid == null) return const Stream.empty();
    Query query = FirebaseFirestore.instance.collection('logs')
        .where('userId', isEqualTo: uid);

    if (_startDate != null) {
      query = query.where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(_startDate!));
    }

    if (_endDate != null) {
      final endOfDay = DateTime(_endDate!.year, _endDate!.month, _endDate!.day, 23, 59, 59);
      query = query.where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(endOfDay));
    }

    return query.orderBy('timestamp', descending: true).snapshots();
  }

Future<void> _showFilterDialog() async {
    DateTime? tempStart = _startDate;
    DateTime? tempEnd = _endDate;

    await showDialog(
  context: context,
  barrierDismissible: true,
  builder: (context) => StatefulBuilder(
    builder: (context, setDialogState) => AlertDialog(
      backgroundColor: Colors.blue.shade700, 
      title: const Text('Filter Logs by Date', style: TextStyle(color: Colors.white),),
      
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Start date
         Row(
  children: [
    const Text('Start Date: ', style: TextStyle(color: Colors.white70)),
    TextButton(
      child: Text(
        tempStart != null
            ? DateFormat('yyyy-MM-dd').format(tempStart!)
            : 'Select',
        style: const TextStyle(color: Colors.white), // <--- set color here
      ),
      onPressed: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: tempStart ?? DateTime.now(),
          firstDate: DateTime(2000),
          lastDate: DateTime.now(),
        );
        if (picked != null) setDialogState(() => tempStart = picked);
      },
    ),
  ],
),

// End Date
Row(
  children: [
    const Text('End Date: ', style: TextStyle(color: Colors.white70)),
    TextButton(
      child: Text(
        tempEnd != null
            ? DateFormat('yyyy-MM-dd').format(tempEnd!)
            : 'Select',
        style: const TextStyle(color: Colors.white), // <--- set color here
      ),
      onPressed: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: tempEnd ?? DateTime.now(),
          firstDate: DateTime(2000),
          lastDate: DateTime.now(),
        );
        if (picked != null) setDialogState(() => tempEnd = picked);
      },
    ),
  ],
),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white, // Button background
                  ),
          onPressed: () {
            setState(() {
              _startDate = tempStart;
              _endDate = tempEnd;
            });
            Navigator.pop(context);
          },
          child: const Text('Apply',style: TextStyle(color: Colors.blue)),
          
        ),
      ],
    ),
  ),
);

  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Activity Log',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
             Row(
      mainAxisAlignment: MainAxisAlignment.end, // aligns button to right
      children: [
        ElevatedButton.icon(
          onPressed: _showFilterDialog,
          icon: const Icon(Icons.filter_alt),
          label: const Text('Filter'),
        ),
        const SizedBox(width: 8),
        if (_startDate != null || _endDate != null)
          TextButton(
            onPressed: () {
              setState(() {
                _startDate = null;
                _endDate = null;
              });
            },
            child: const Text(
              'Clear Filter',
              style: TextStyle(color: Colors.white70),
            ),
          ),
      ],
    ),
    const SizedBox(height: 8),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _getLogStream(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return const Center(
                      child: Text(
                        'No activity logs yet.',
                        style: TextStyle(color: Colors.white70),
                      ),
                    );
                  }

                  final logs = snapshot.data!.docs;

                  // Group logs by day
                  final Map<String, List<QueryDocumentSnapshot>> logsByDay = {};
                  for (var log in logs) {
                    final data = log.data() as Map<String, dynamic>;
                    final timestamp = data['timestamp'] as Timestamp?;
                    
                    String dateKey;if (timestamp != null) {
                  dateKey = DateFormat('yyyy-MM-dd').format(timestamp.toDate());
                        } else {
                          dateKey = 'Unknown Date';
                        }
                    logsByDay.putIfAbsent(dateKey, () => []).add(log);
                  }

                  final sortedDates = logsByDay.keys.toList()
                    ..sort((a, b) => b.compareTo(a));

                  return ListView.builder(
                    padding: EdgeInsets.zero,
                    itemCount: sortedDates.length,
                    itemBuilder: (context, index) {
                      final date = sortedDates[index];
                      final dayLogs = logsByDay[date]!;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Day header
                          // Day header
Padding(
  padding: const EdgeInsets.symmetric(vertical: 8),
  child: Text(
    date != 'Unknown Date'
        ? DateFormat('EEEE, MMM d, yyyy').format(DateTime.parse(date))
        : 'Loading...',
    style: const TextStyle(
      color: Colors.white,
      fontSize: 16,
      fontWeight: FontWeight.bold,
    ),
  ),
),
                          // Logs for the day
                          ...dayLogs.map((log) {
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
                                        fontWeight: FontWeight.bold),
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
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
