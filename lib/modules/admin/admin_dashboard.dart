import 'package:flutter/material.dart';

import 'door_control.dart'; // Your dashboard content (door control & welcome card)
import 'admin_log.dart';
import 'admin_enroll.dart';
import 'admin_user_list.dart';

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
                    Text(
                      'BIOLOCK',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.logout, color: Colors.white),
                      label: const Text('Logout', style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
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
