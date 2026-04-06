import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart' as rtdb;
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

  Future<void> _loadCurrentUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() => uid = user.uid);
  }

Future<List<Map<String, dynamic>>> _processLogs(dynamic raw) async {
  if (raw == null || raw is! Map || uid == null) return [];

  final List<Map<String, dynamic>> logs = [];

  final fingerprintSnap = await rtdb.FirebaseDatabase.instance.ref("fingerprintUsers").get();
  final usersSnap = await rtdb.FirebaseDatabase.instance.ref("users").get();

  Map fingerprintMap = {};
  Map usersMap = {};

  if (fingerprintSnap.value is Map) fingerprintMap = Map.from(fingerprintSnap.value as Map);
  if (usersSnap.value is Map) usersMap = Map.from(usersSnap.value as Map);

  final values = Map<dynamic, dynamic>.from(raw);

  values.forEach((logKey, logValue) {
    if (logValue is! Map) return;

    final log = Map<String, dynamic>.from(logValue);

    final logUserId = log['userId']?.toString() ?? '';

    // ✅ FILTER USER ONLY
    if (logUserId != uid) return;

    final fingerId = log['fingerId'] is int ? log['fingerId'] : null;

    DateTime? ts;
    final t = log['timestamp'];
    if (t is int) ts = DateTime.fromMillisecondsSinceEpoch(t * 1000);
    else if (t is double) ts = DateTime.fromMillisecondsSinceEpoch(t.toInt() * 1000);

    if (_startDate != null && ts != null && ts.isBefore(_startDate!)) return;
    if (_endDate != null && ts != null && ts.isAfter(DateTime(_endDate!.year, _endDate!.month, _endDate!.day, 23, 59, 59))) return;

    String fullName = 'Unknown';
    String source = 'UNKNOWN';

    if (logUserId.isNotEmpty && usersMap.containsKey(logUserId)) {
      final user = Map<String, dynamic>.from(usersMap[logUserId]);
      fullName = "${user['firstName'] ?? ''} ${user['lastName'] ?? ''}".trim();
      source = 'MOBILE_APP';
    }

    if (fingerId != null &&
        fingerprintMap.values.any((device) =>
            device is Map && device.containsKey(fingerId.toString()))) {
      for (var device in fingerprintMap.values) {
        if (device is Map && device.containsKey(fingerId.toString())) {
          final fpUser = Map<String, dynamic>.from(device[fingerId.toString()]);
          fullName = fpUser['fullName'] ?? fullName;
          source = 'FINGERPRINT';
          break;
        }
      }
    }

    logs.add({
      'fullName': fullName,
      'action': (log['action'] ?? 'UNKNOWN').toString().toUpperCase(),
      'direction': log['direction'] ?? '',
      'timestamp': ts,
      'source': source,
    });
  });

  logs.sort((a, b) => (b['timestamp'] ?? DateTime(0))
      .compareTo(a['timestamp'] ?? DateTime(0)));

  return logs;
}

  Stream<List<Map<String, dynamic>>> _getUserLogStream() async* {
    while (uid == null) await Future.delayed(const Duration(milliseconds: 50));

    final logsRef =
        rtdb.FirebaseDatabase.instance.ref("doorLogs/08F3B4F4E9D4");

    final firstSnap = await logsRef.get();
    yield await _processLogs(firstSnap.value);

    yield* logsRef.onValue.asyncMap(
      (event) => _processLogs(event.snapshot.value),
    );
  }


  Future<void> _showFilterDialog() async {
    DateTime? tempStart = _startDate;
    DateTime? tempEnd = _endDate;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: Colors.blue.shade700,
          title: const Text('Filter Logs by Date', style: TextStyle(color: Colors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Text('Start Date: ', style: TextStyle(color: Colors.white70)),
                  TextButton(
                    child: Text(tempStart != null ? DateFormat('yyyy-MM-dd').format(tempStart!) : 'Select', style: const TextStyle(color: Colors.white)),
                    onPressed: () async {
                      final picked = await showDatePicker(context: context, initialDate: tempStart ?? DateTime.now(), firstDate: DateTime(2000), lastDate: DateTime.now());
                      if (picked != null) setDialogState(() => tempStart = picked);
                    },
                  ),
                ],
              ),
              Row(
                children: [
                  const Text('End Date: ', style: TextStyle(color: Colors.white70)),
                  TextButton(
                    child: Text(tempEnd != null ? DateFormat('yyyy-MM-dd').format(tempEnd!) : 'Select', style: const TextStyle(color: Colors.white)),
                    onPressed: () async {
                      final picked = await showDatePicker(context: context, initialDate: tempEnd ?? DateTime.now(), firstDate: DateTime(2000), lastDate: DateTime.now());
                      if (picked != null) setDialogState(() => tempEnd = picked);
                    },
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel', style: TextStyle(color: Colors.white70))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.white),
              onPressed: () {
                setState(() { _startDate = tempStart; _endDate = tempEnd; });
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
            const Text('Activity Log', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ElevatedButton.icon(onPressed: _showFilterDialog, icon: const Icon(Icons.filter_alt), label: const Text('Filter')),
                const SizedBox(width: 8),
                if (_startDate != null || _endDate != null)
                  TextButton(
                    onPressed: () => setState(() { _startDate = null; _endDate = null; }),
                    child: const Text('Clear Filter', style: TextStyle(color: Colors.white70)),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: _getUserLogStream(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                  final logs = snapshot.data ?? [];
                  if (logs.isEmpty) return const Center(child: Text('No activity logs yet.', style: TextStyle(color: Colors.white70)));

                  final Map<String, List<Map<String, dynamic>>> logsByDay = {};
                  for (var log in logs) {
                    final ts = log['timestamp'] as DateTime?;
                    final dateKey = ts != null ? DateFormat('yyyy-MM-dd').format(ts) : 'Unknown Date';
                    logsByDay.putIfAbsent(dateKey, () => []).add(log);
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
                              date != 'Unknown Date' ? DateFormat('EEEE, MMM d, yyyy').format(DateTime.parse(date)) : 'Loading...',
                              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                          ),
                          ...dayLogs.map((log) {
                            final fullName = log['fullName'] ?? 'Unknown';
                            final action = (log['action'] ?? 'unknown').toString().toUpperCase();
                            final source = (log['source'] ?? 'unknown').toString().toUpperCase();
                            final ts = log['timestamp'] as DateTime?;
                            final timeStr = ts != null ? DateFormat('hh:mm a').format(ts) : 'No timestamp';
                            final direction = log['direction'] ?? '';

                            String displayAction = source.contains('APP') ? '$action (REMOTE ACCESS)' : direction != '' ? '$action ($direction)' : action;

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
                                  Icon(source.contains('FINGER') ? Icons.fingerprint : Icons.smartphone,
                                      color: source.contains('FINGER') ? Colors.green : Colors.blue),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(fullName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                        const SizedBox(height: 4),
                                        Text(displayAction, style: const TextStyle(color: Colors.white70)),
                                        const SizedBox(height: 4),
                                        Text('Time: $timeStr', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: source.contains('FINGER') ? Colors.green.withOpacity(0.2) : Colors.blue.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(source, style: TextStyle(color: source.contains('FINGER') ? Colors.green : Colors.blue, fontSize: 10, fontWeight: FontWeight.bold)),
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