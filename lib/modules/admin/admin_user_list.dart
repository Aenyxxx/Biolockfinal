import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'dart:ui';
import 'package:intl/intl.dart';

class AdminUserListPage extends StatefulWidget {
  const AdminUserListPage({super.key});

  @override
  State<AdminUserListPage> createState() => _AdminUserListPageState();
}

class _AdminUserListPageState extends State<AdminUserListPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  final DatabaseReference _usersRef = FirebaseDatabase.instance.ref().child('users');

  /// Edit User Dialog for RTDB
  void _showEditUserDialogRTDB(String key, Map<String, dynamic> data) {
    final firstNameController = TextEditingController(text: data['firstName'] ?? '');
    final lastNameController = TextEditingController(text: data['lastName'] ?? '');
    final emailController = TextEditingController(text: data['email'] ?? '');
    bool isActive = data['active'] ?? true;

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => Stack(
        children: [
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
            child: Container(color: Colors.black.withOpacity(0.3)),
          ),
          Center(
            child: Material(
              color: Colors.transparent,
              child: Container(
                width: 360,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF165BF7),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white24),
                ),
                child: StatefulBuilder(
                  builder: (context, setModalState) => Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Edit User', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),
                      _buildInputField(controller: firstNameController, label: 'First Name'),
                      const SizedBox(height: 10),
                      _buildInputField(controller: lastNameController, label: 'Last Name'),
                      const SizedBox(height: 10),
                      _buildInputField(controller: emailController, label: 'Email'),
                      const SizedBox(height: 14),
                      const Text('Status', style: TextStyle(color: Colors.white70)),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<bool>(
                        value: isActive,
                        dropdownColor: Colors.blue.shade700,
                        items: const [
                          DropdownMenuItem(value: true, child: Text('Active')),
                          DropdownMenuItem(value: false, child: Text('Inactive')),
                        ],
                        onChanged: (value) => setModalState(() => isActive = value ?? true),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: Colors.white.withOpacity(0.15),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                        ),
                        style: const TextStyle(color: Colors.white),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel', style: TextStyle(color: Colors.white70))),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () async {
                              await _usersRef.child(key).update({
                                'firstName': firstNameController.text.trim(),
                                'lastName': lastNameController.text.trim(),
                                'email': emailController.text.trim(),
                                'active': isActive,
                              });
                              Navigator.pop(context);
                            },
                            child: const Text('Save'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Delete User Dialog for RTDB
  

  Widget _buildInputField({required TextEditingController controller, required String label}) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        filled: true,
        fillColor: Colors.white.withOpacity(0.15),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
            // Total Users
            StreamBuilder<DatabaseEvent>(
              stream: _usersRef.onValue,
              builder: (context, snapshot) {
                if (!snapshot.hasData || snapshot.data!.snapshot.value == null) return const Center(child: Text('0', style: TextStyle(color: Colors.white)));
                final Map<dynamic, dynamic> usersMap = snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(14)),
                  child: Column(
                    children: [
                      const Text('Total Users', style: TextStyle(color: Colors.white70)),
                      const SizedBox(height: 6),
                      Text(usersMap.length.toString(), style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 24),

            // Title + Search
            Row(
              children: [
                const Expanded(
                  child: Text('User List', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                ),
                SizedBox(
                  width: 220,
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _searchQuery = value.toLowerCase()),
                    decoration: InputDecoration(
                      hintText: 'Search...',
                      hintStyle: const TextStyle(color: Colors.white54),
                      prefixIcon: const Icon(Icons.search, color: Colors.white70),
                      filled: true,
                      fillColor: Colors.white.withOpacity(0.15),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                    ),
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // User List
            Expanded(
              child: StreamBuilder<DatabaseEvent>(
                stream: _usersRef.orderByChild('createdAt').onValue,
                builder: (context, snapshot) {
                  if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final Map<dynamic, dynamic> usersMap = snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
                  final usersList = usersMap.entries.map((e) {
                    final data = Map<String, dynamic>.from(e.value);
                    data['key'] = e.key;
                    return data;
                  }).toList();

                  // Search filter
                  final filteredUsers = usersList.where((data) {
                    final firstName = (data['firstName'] ?? '').toString().toLowerCase();
                    final lastName = (data['lastName'] ?? '').toString().toLowerCase();
                    final email = (data['email'] ?? '').toString().toLowerCase();
                    return firstName.contains(_searchQuery) || lastName.contains(_searchQuery) || email.contains(_searchQuery);
                  }).toList();

                  return ListView.builder(
                    itemCount: filteredUsers.length,
                    itemBuilder: (context, index) {
                      final data = filteredUsers[index];
                      final firstName = data['firstName'] ?? '';
                      final lastName = data['lastName'] ?? '';
                      final email = data['email'] ?? '';
                      String createdAtText = '—';

                      if (data['createdAt'] != null) {
                        final DateTime localDate = DateTime.fromMillisecondsSinceEpoch(data['createdAt']).toLocal();
                        createdAtText = DateFormat('MMM dd, yyyy • hh:mm a').format(localDate);
                      }
                      final bool isActive = data['active'] ?? true;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('$firstName $lastName', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 4),
                                  Text(email, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                                  const SizedBox(height: 6),
                                  Text('Created: $createdAtText', style: const TextStyle(color: Colors.white60, fontSize: 12)),
                                  Row(
                                    children: [
                                      Icon(Icons.circle, size: 10, color: isActive ? Colors.green : Colors.red),
                                      const SizedBox(width: 6),
                                      Text(isActive ? 'Active' : 'Inactive', style: TextStyle(color: isActive ? Colors.green : Colors.red, fontSize: 12)),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            IconButton(icon: const Icon(Icons.edit, color: Colors.white), onPressed: () => _showEditUserDialogRTDB(data['key'], data)),
                            
                          ],
                        ),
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