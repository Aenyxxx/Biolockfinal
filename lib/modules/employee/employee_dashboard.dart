import 'package:flutter/material.dart';

import 'dashboard.dart';
import 'employee_door_control.dart';
import 'employee_log.dart';

class EmployeeDashboard extends StatefulWidget {
  
  final String username;

  const EmployeeDashboard({super.key, required this.username, });

  @override
  State<EmployeeDashboard> createState() => _EmployeeDashboardState();
}

class _EmployeeDashboardState extends State<EmployeeDashboard>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this); // 3 tabs now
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
              // 🔹 Top bar (logout)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'BIOLOCK',
                      style: TextStyle(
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
                    Tab(text: 'Dashboard'),
                    Tab(text: 'Activity Log'),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 🔹 Tab content
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children:  [
                    EmployeeDoorControlPage(),   // Door control page
                    EmployeeDashboardPage(tabController: _tabController),     // Dashboard page
                    EmployeeLogPage(),           // Activity log page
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
