import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart' as rtdb;
import 'package:intl/intl.dart';

class AdminLogPage extends StatefulWidget {
  const AdminLogPage({super.key});

  @override
  State<AdminLogPage> createState() => _AdminLogPageState();
}

class _AdminLogPageState extends State<AdminLogPage> {
  String role = 'admin'; // default role
  String? uid; // optional user-specific logs

  DateTime? _startDate;
  DateTime? _endDate;

  Future<List<Map<String, dynamic>>> _processLogs(
    dynamic raw,
    rtdb.DatabaseReference fingerprintRef,  
    rtdb.DatabaseReference usersRef,
    String deviceId,
  ) async {
    if (raw == null || raw is! Map) return [];

    final fingerprintSnap = await fingerprintRef.get();
    final usersSnap = await usersRef.get();

    Map fingerprintMap = {};
    Map usersMap = {};

    if (fingerprintSnap.value is Map) {
      fingerprintMap =
          Map<dynamic, dynamic>.from(fingerprintSnap.value as Map);
    }

    if (usersSnap.value is Map) {
      usersMap =
          Map<dynamic, dynamic>.from(usersSnap.value as Map);
    }

    final values = Map<dynamic, dynamic>.from(raw);

    List<Map<String, dynamic>> logs = [];

    values.forEach((logId, logValue) {
      if (logValue is! Map) return;

      final log = Map<String, dynamic>.from(logValue);

      DateTime? ts;
      final t = log['timestamp'];
      if (t is int) {
        ts = DateTime.fromMillisecondsSinceEpoch(t * 1000);
      } else if (t is double) {
        ts = DateTime.fromMillisecondsSinceEpoch(t.toInt() * 1000);
      }

      String userId = (log['userId'] ?? '').toString();
      int? fingerId = log['fingerId'] is int ? log['fingerId'] : null;

      String fullName = log['fullName'] ?? "Unknown User";

      // APP USERS
      if (userId.isNotEmpty && usersMap.containsKey(userId)) {
        final user = Map<String, dynamic>.from(usersMap[userId]);
        fullName =
            "${user['firstName'] ?? ''} ${user['lastName'] ?? ''}".trim();
      }

      // FINGERPRINT USERS
      if (fingerId != null &&
          fingerprintMap.containsKey(deviceId) &&
          fingerprintMap[deviceId].containsKey(fingerId.toString())) {

        final fpUser = Map<String, dynamic>.from(
            fingerprintMap[deviceId][fingerId.toString()]);

        fullName = fpUser['fullName'] ?? fullName;
      }

      String sourceRaw =
          (log['source'] ?? '').toString().toLowerCase();

      String source = sourceRaw.contains('finger')
          ? 'FINGERPRINT'
          : sourceRaw.contains('app')
              ? 'MOBILE_APP'
              : 'UNKNOWN';

      logs.add({
        'id': logId.toString(),
        'fullName': fullName,
        'action': (log['action'] ?? 'UNKNOWN').toString().toUpperCase(),
        'direction': (log['direction'] ?? '').toString().toUpperCase(),
        'timestamp': ts,
        'source': source,
        'userId': userId,
      });
    });

    logs.sort((a, b) =>
        (b['timestamp'] ?? DateTime(0))
            .compareTo(a['timestamp'] ?? DateTime(0)));

    return logs;
  }

  Stream<List<Map<String, dynamic>>> _getLogStream() async* {
    final deviceId = "08F3B4F4E9D4";

    final logsRef =
        rtdb.FirebaseDatabase.instance.ref("doorLogs/$deviceId");
    final fingerprintRef =
        rtdb.FirebaseDatabase.instance.ref("fingerprintUsers");
    final usersRef =
        rtdb.FirebaseDatabase.instance.ref("users");

    // ✅ FIRST LOAD (IMPORTANT)
    final firstSnapshot = await logsRef.get();

    yield await _processLogs(
      firstSnapshot.value,
      fingerprintRef,
      usersRef,
      deviceId,
    );

    // ✅ REALTIME UPDATES
    yield* logsRef.onValue.asyncMap((event) async {
      return await _processLogs(
        event.snapshot.value,
        fingerprintRef,
        usersRef,
        deviceId,
      );
    });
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
          title: const Text('Filter Logs by Date', style: TextStyle(color: Colors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Start Date
              Row(
                children: [
                  const Text('Start Date: ', style: TextStyle(color: Colors.white70)),
                  TextButton(
                    child: Text(
                      tempStart != null ? DateFormat('yyyy-MM-dd').format(tempStart!) : 'Select',
                      style: const TextStyle(color: Colors.white),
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
                      tempEnd != null ? DateFormat('yyyy-MM-dd').format(tempEnd!) : 'Select',
                      style: const TextStyle(color: Colors.white),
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
              style: ElevatedButton.styleFrom(backgroundColor: Colors.white),
              onPressed: () {
                setState(() {
                  _startDate = tempStart;
                  _endDate = tempEnd;
                });
                Navigator.pop(context);
              },
              child: const Text('Apply', style: TextStyle(color: Colors.blue)),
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
              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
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
                    child: const Text('Clear Filter', style: TextStyle(color: Colors.white70)),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: _getLogStream(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final logs = snapshot.data ?? [];

                  if (logs.isEmpty) {
                    return const Center(
                      child: Text('No activity logs yet.', style: TextStyle(color: Colors.white70)),
                    );
                  }

                  // Group logs by day
                  final Map<String, List<Map<String, dynamic>>> logsByDay = {};
                  for (var data in logs) {
                    final timestamp = data['timestamp'] as DateTime?;
                    final dateKey = timestamp != null
                        ? DateFormat('yyyy-MM-dd').format(timestamp)
                        : 'Unknown Date';
                    logsByDay.putIfAbsent(dateKey, () => []).add(data);
                  }

                  final sortedDates = logsByDay.keys.toList()..sort((a, b) => b.compareTo(a));

                  return ListView.builder(
                    padding: EdgeInsets.zero,
                    itemCount: sortedDates.length,
                    itemBuilder: (context, index) {
                      final date = sortedDates[index];
                      final dayLogs = logsByDay[date]!;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              DateFormat('EEEE, MMM d, yyyy').format(DateTime.parse(date)),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                          ...dayLogs.map((data) {
                            final fullName = data['fullName'] ?? 'Unknown';
                            final action = (data['action'] ?? 'unknown').toString().toUpperCase();
                            final source = (data['source'] ?? 'unknown').toString().toUpperCase();
                            final timestamp = data['timestamp'] as DateTime?;
                            final timeString = timestamp != null
                                ? DateFormat('hh:mm a').format(timestamp)
                                : 'No timestamp';
                            final direction = data['direction'] ?? '';

                            String displayText;

                            if (source == 'APP' || source == 'MOBILE_APP') {
                              displayText = '$action (REMOTE ACCESS)';
                            } else if (direction != '') {
                              displayText = '$action ($direction)';
                            } else {
                              displayText = action;
                            }
                            return Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: Colors.white24),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    source.toUpperCase() == 'FINGERPRINT'
                                        ? Icons.fingerprint
                                        : Icons.smartphone,
                                    color: source.toUpperCase() == 'FINGERPRINT'
                                        ? Colors.green
                                        : Colors.blue,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(fullName,
                                            style: const TextStyle(
                                                color: Colors.white, fontWeight: FontWeight.bold)),
                                        const SizedBox(height: 4),
                                        Text(
                                          displayText,
                                          style: const TextStyle(color: Colors.white70),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Time: $timeString',
                                          style: const TextStyle(color: Colors.white54, fontSize: 12),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: source.toUpperCase() == 'FINGERPRINT'
                                          ? Colors.green.withOpacity(0.2)
                                          : Colors.blue.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      source,
                                      style: TextStyle(
                                        color: source.toUpperCase() == 'FINGERPRINT'
                                            ? Colors.green
                                            : Colors.blue,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  )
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