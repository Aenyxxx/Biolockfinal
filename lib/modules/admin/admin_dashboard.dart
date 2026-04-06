import 'package:flutter/material.dart';
import 'package:bio_lock_v2/bluetooth_manager.dart';
import 'package:bio_lock_v2/auth/login_screen.dart';

import 'door_control.dart'; // Your dashboard content (door control & welcome card)
import 'admin_log.dart';
import 'admin_enroll.dart';
import 'admin_user_list.dart';
import 'dart:ui';


class AdminDashboard extends StatefulWidget {
  final String username;

  const AdminDashboard({super.key, required this.username});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
  Future<void> _logout() async {
    // 1️⃣ Disconnect Bluetooth first
    if (BluetoothManager.device != null) {
      try {
        await BluetoothManager.device!.disconnect();
      } catch (e) {
        debugPrint("Bluetooth disconnect error: $e");
      }

      BluetoothManager.device = null;
      BluetoothManager.doorCharacteristic = null;
    }

    if (!mounted) return;

    // 2️⃣ Navigate to LoginPage and clear the dashboard from stack
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  Future<void> _showNotificationDialog() async {
  await showDialog(
    context: context,
    barrierDismissible: true, // can close by tapping outside
    builder: (context) {
      return Stack(
        children: [
          // 🔹 SAME blur background
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
            child: Container(color: Colors.black.withOpacity(0.3)),
          ),

          // 🔹 SAME dialog style
          Center(
            child: AlertDialog(
              backgroundColor: const Color(0xFF165BF7),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 🔔 Icon (same style as logout)
                  const Icon(Icons.notifications, color: Colors.white, size: 40),

                  const SizedBox(height: 12),

                  // 🔹 Title (same styling)
                  const Text(
                    'Notifications',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 12),

                  // 🔹 Placeholder content
                  const Text(
                    'No failed attempts yet.',
                    style: TextStyle(color: Colors.white70),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 24),

                  // 🔹 SAME button style as logout (just one button)
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white24,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Close',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    },
  );
}

  Future<void> _showLogoutDialog() async {
  await showDialog(
    context: context,
    barrierDismissible: false, // must choose
    builder: (context) {
      return Stack(
        children: [
          // 🔹 Blur background
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
            child: Container(color: Colors.black.withOpacity(0.3)),
          ),

          // 🔹 Dialog
          Center(
            child: AlertDialog(
              backgroundColor: const Color(0xFF165BF7),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.logout, color: Colors.white, size: 40),
                  const SizedBox(height: 12),
                  const Text(
                    'Confirm Logout',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Are you sure you want to log out?',
                    style: TextStyle(color: Colors.white70),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [

                      // ❌ Cancel (ONLY close dialog)
                      ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white24,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),

                      ElevatedButton(
                        onPressed: () async {
                          Navigator.pop(context); // just close the dialog
                          await _logout(); // call the separate logout function
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.redAccent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Logout',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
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
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF1E63F0),
              Color(0xFF0D2C8B),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // 🔹 Top bar (keep logout exactly as before)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Row(
  mainAxisAlignment: MainAxisAlignment.spaceBetween,
  children: [
    // 🔹 Left side (Title)
    Text(
      'BIOLOCK',
      style: const TextStyle(
        color: Colors.white,
        fontSize: 22,
        fontWeight: FontWeight.w800,
      ),
    ),

    // 🔹 Right side (Notification + Logout grouped)
    Row(
      children: [
        // 🔔 Notification Button
        IconButton(
          onPressed: _showNotificationDialog,
          icon: const Icon(Icons.notifications, color: Colors.white),
          tooltip: 'Notifications',
        ),

        const SizedBox(width: 8), // 👈 spacing to avoid misclick

        // 🔓 Logout Button
        TextButton.icon(
          onPressed: _showLogoutDialog,
          icon: const Icon(Icons.logout, color: Colors.white),
          label: const Text(
            'Logout',
            style: TextStyle(color: Colors.white),
          ),
        ),
      ],
    ),
  ],
)
              ),

              // 🔹 Tab bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TabBar(
                  controller: _tabController,
                  isScrollable: true,
                  indicatorColor: Colors.white,
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.white70,
                  tabs: const [
                    Tab(text: 'Door Control'),
                    Tab(text: 'Activity Log'),
                    Tab(text: 'Enroll'),
                    Tab(text: 'Users'),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 🔹 Tab content
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children:  [
                    AdminControlDoorPage(), // Your dashboard UI (with welcome card)
                    AdminLogPage(),
                    AdminEnrollPage(),
                    AdminUserListPage(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
