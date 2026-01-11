import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:date_field/date_field.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class TeamManagement extends StatefulWidget {
  const TeamManagement({super.key});

  @override
  State<TeamManagement> createState() => _TeamManagementState();
}

class _TeamManagementState extends State<TeamManagement> {
  final supabase = Supabase.instance.client;
  final dateFormat = DateFormat('dd MMM yyyy');

  String? currentOwnerId;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchOwnerId();
  }

  // --- LOGIKA UTAMA (TIDAK DIUBAH) ---
  Future<void> _fetchOwnerId() async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) return;

      final userData =
          await supabase
              .from('profiles')
              .select('id, role, manager_id')
              .eq('id', user.id)
              .single();

      setState(() {
        if (userData['role'] == 'MANAJEMEN_WO') {
          currentOwnerId = userData['id'];
        } else {
          currentOwnerId = userData['manager_id'];
        }
        isLoading = false;
      });
    } catch (e) {
      debugPrint("Error fetching owner ID: $e");
      setState(() => isLoading = false);
    }
  }

  // --- ACTIONS: SYSTEM ACCOUNTS ---
  Future<void> _addSystemAccount({
    required String email,
    required String password,
    required String fullName,
  }) async {
    if (currentOwnerId == null) return;

    const String mySupabaseUrl = 'https://hpzufhjbywxnkzcgjpsr.supabase.co';
    const String mySupabaseKey =
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImhwenVmaGpieXd4bmt6Y2dqcHNyIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjMzMDQxOTcsImV4cCI6MjA3ODg4MDE5N30.NmzK3ve9vdYIF8cg9uIXkGKioHUi4rovOnkOJpuNogU';

    try {
      final url = Uri.parse('$mySupabaseUrl/auth/v1/signup');
      final response = await http.post(
        url,
        headers: {'apikey': mySupabaseKey, 'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );

      if (response.statusCode != 200) {
        final errorData = jsonDecode(response.body);
        throw errorData['msg'] ??
            errorData['error_description'] ??
            "Failed to create account";
      }

      final responseData = jsonDecode(response.body);
      final newUserId = responseData['id'] ?? responseData['user']?['id'];
      final newUserToken = responseData['access_token'];

      if (newUserId == null) throw "Failed to retrieve User ID.";
      if (newUserToken == null) {
        throw "Account created but verify email is required. Please disable 'Confirm Email' in Supabase Auth settings.";
      }

      final tempRestClient = PostgrestClient(
        '$mySupabaseUrl/rest/v1',
        headers: {
          'apikey': mySupabaseKey,
          'Authorization': 'Bearer $newUserToken',
        },
      );

      await tempRestClient.from('profiles').upsert({
        'id': newUserId,
        'full_name': fullName,
        'role': 'TIM_INTERNAL_WO',
        'manager_id': currentOwnerId,
        'is_active': true,
      });

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Account created successfully!"),
            backgroundColor: Colors.green,
          ),
        );
      }
      setState(() {});
    } catch (e) {
      if (mounted) {
        String message = e.toString();
        if (message.contains("User already registered")) {
          message = "Email is already registered!";
        }
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $message")));
      }
    }
  }

  Future<void> _deleteSystemAccount(String id, String name) async {
    try {
      await supabase.rpc('delete_team_user', params: {'target_user_id': id});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("$name account has been permanently deleted."),
            backgroundColor: Colors.green,
          ),
        );
      }
      setState(() {});
    } catch (e) {
      if (mounted) {
        String errorMessage = e.toString();
        if (errorMessage.contains("Unauthorized")) {
          errorMessage = "You are not authorized to delete this user.";
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error: $errorMessage"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // --- ACTIONS: TEAM PROFILES ---
  Future<void> _addOrUpdateMember({
    String? id,
    required String name,
    required String role,
    required String status,
    required DateTime joinedDate,
  }) async {
    if (currentOwnerId == null) return;
    try {
      final data = {
        'manager_id': currentOwnerId,
        'name': name,
        'role': role,
        'status': status,
        'joined_date': joinedDate.toIso8601String(),
      };
      if (id == null) {
        await supabase.from('team_members').insert(data);
      } else {
        await supabase.from('team_members').update(data).eq('id', id);
      }
      setState(() {});
      if (mounted) Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  Future<void> _deleteMember(String id) async {
    try {
      await supabase.from('team_members').delete().eq('id', id);
      setState(() {});
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    // FIX 1: Mengurangi padding desktop agar tabel lebih lebar
    final horizontalPadding = isMobile ? 20.0 : 40.0;

    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (currentOwnerId == null) {
      return const Scaffold(
        body: Center(child: Text("Error: No Manager linked.")),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Container(height: 80),
            Expanded(
              child: SingleChildScrollView(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!isMobile) ...[
                        const Text(
                          "Team Management",
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                        const SizedBox(height: 30),
                      ],

                      // --- SECTION 1: SYSTEM ACCOUNTS ---
                      if (isMobile)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildSectionHeader(
                              "System Accounts",
                              "Users with login access",
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: _buildAddButton(
                                label: "Add Account",
                                onTap: () {
                                  showDialog(
                                    context: context,
                                    builder:
                                        (context) => SystemAccountDialog(
                                          isMobile: isMobile,
                                          onSave: _addSystemAccount,
                                        ),
                                  );
                                },
                              ),
                            ),
                          ],
                        )
                      else
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: _buildSectionHeader(
                                "System Accounts",
                                "Users with login access (Internal Team & Clients)",
                              ),
                            ),
                            _buildAddButton(
                              label: "Add Account",
                              onTap: () {
                                showDialog(
                                  context: context,
                                  builder:
                                      (context) => SystemAccountDialog(
                                        isMobile: isMobile,
                                        onSave: _addSystemAccount,
                                      ),
                                );
                              },
                            ),
                          ],
                        ),

                      const SizedBox(height: 15),
                      _buildSystemAccountsTable(isMobile),

                      const SizedBox(height: 40),

                      // --- SECTION 2: TEAM PROFILES ---
                      if (isMobile)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildSectionHeader(
                              "Team Profiles",
                              "Staff members (Non-login)",
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: _buildAddButton(
                                label: "Add Member",
                                onTap: () {
                                  showDialog(
                                    context: context,
                                    builder:
                                        (context) => MemberDialog(
                                          isMobile: isMobile,
                                          onSave: _addOrUpdateMember,
                                        ),
                                  );
                                },
                              ),
                            ),
                          ],
                        )
                      else
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: _buildSectionHeader(
                                "Team Profiles",
                                "Staff members / Crew (Non-login)",
                              ),
                            ),
                            _buildAddButton(
                              label: "Add Member",
                              onTap: () {
                                showDialog(
                                  context: context,
                                  builder:
                                      (context) => MemberDialog(
                                        isMobile: isMobile,
                                        onSave: _addOrUpdateMember,
                                      ),
                                );
                              },
                            ),
                          ],
                        ),

                      const SizedBox(height: 15),
                      _buildTeamProfilesTable(isMobile),
                      if (isMobile) const SizedBox(height: 50),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        Text(
          subtitle,
          style: const TextStyle(fontSize: 14, color: Colors.grey),
        ),
      ],
    );
  }

  Widget _buildAddButton({required String label, required VoidCallback onTap}) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: const Icon(Icons.add, size: 18),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xffE673B2),
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      ),
    );
  }

  // --- TABEL 1: SYSTEM ACCOUNTS ---
  Widget _buildSystemAccountsTable(bool isMobile) {
    return StreamBuilder(
      stream: supabase
          .from('profiles')
          .stream(primaryKey: ['id'])
          .order('full_name', ascending: true),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final allUsers = snapshot.data as List<dynamic>;
        final users =
            allUsers.where((u) {
              final id = u['id'];
              final mgrId = u['manager_id'];
              return id == currentOwnerId || mgrId == currentOwnerId;
            }).toList();

        if (users.isEmpty) return _emptyState("No system accounts found.");

        if (isMobile) {
          return Column(
            children:
                users.map((user) {
                  return _buildMobileCard(
                    context: context,
                    name: user['full_name'] ?? 'System User',
                    subtitle: 'ID: ${user['id'].toString().substring(0, 8)}...',
                    role: user['role'] ?? '-',
                    status: (user['is_active'] ?? true) ? "Active" : "Inactive",
                    isActive: user['is_active'] ?? true,
                    roleBadgeBg:
                        user['role'] == 'MANAJEMEN_WO'
                            ? const Color(0xffEFE8F3)
                            : (user['role'] == 'CLIENT'
                                ? const Color(0xffF9ECE8)
                                : const Color(0xffE6F7ED)),
                    roleBadgeTxt:
                        user['role'] == 'MANAJEMEN_WO'
                            ? const Color(0xff917492)
                            : (user['role'] == 'CLIENT'
                                ? const Color(0xffD7ADAD)
                                : const Color(0xff68B3A2)),
                    isMe: user['id'] == supabase.auth.currentUser?.id,
                    onDelete: () {
                      _showDeleteDialog(
                        title: "Delete Account?",
                        content:
                            "Are you sure you want to remove ${user['full_name']}?",
                        onConfirm: () {
                          _deleteSystemAccount(
                            user['id'],
                            user['full_name'] ?? 'User',
                          );
                        },
                      );
                    },
                  );
                }).toList(),
          );
        }

        return _tableContainer(
          child: DataTable(
            horizontalMargin: 24,
            columnSpacing: 40, // Memberikan ruang lebih antar kolom
            columns: [
              _headerColumn("NAME / ID"),
              _headerColumn("ROLE"),
              _headerColumn("STATUS"),
              const DataColumn(label: Text("")),
            ],
            rows:
                users.map((user) {
                  final role = user['role'] ?? '-';
                  final bool isActive = user['is_active'] ?? true;
                  final bool isMe = user['id'] == supabase.auth.currentUser?.id;

                  Color badgeBg = Colors.blue.withOpacity(0.1);
                  Color badgeTxt = Colors.blue;
                  if (role == 'MANAJEMEN_WO') {
                    badgeBg = const Color(0xffEFE8F3);
                    badgeTxt = const Color(0xff917492);
                  } else if (role == 'CLIENT') {
                    badgeBg = const Color(0xffF9ECE8);
                    badgeTxt = const Color(0xffD7ADAD);
                  } else {
                    badgeBg = const Color(0xffE6F7ED);
                    badgeTxt = const Color(0xff68B3A2);
                  }

                  return DataRow(
                    cells: [
                      DataCell(
                        Row(
                          mainAxisSize:
                              MainAxisSize.min, // Agar tidak memaksa lebar
                          children: [
                            CircleAvatar(
                              backgroundColor: const Color(0xFFEEDAE5),
                              child: const Icon(
                                Icons.person,
                                color: Color(0xffE673B2),
                              ),
                            ),
                            const SizedBox(width: 12),
                            // Jangan gunakan Expanded di sini jika menyebabkan error layout di DataTable
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  user['full_name'] ?? 'System User',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  'ID: ${user['id'].toString().substring(0, 8)}...',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      DataCell(
                        _statusBadge(role.toString(), badgeBg, badgeTxt),
                      ),
                      DataCell(
                        _statusBadge(
                          isActive ? "Active" : "Inactive",
                          isActive
                              ? const Color(0xffE6F7ED)
                              : const Color(0xffFEEBEB),
                          isActive ? const Color(0xff68B3A2) : Colors.red,
                        ),
                      ),
                      DataCell(
                        isMe
                            ? const SizedBox.shrink()
                            : IconButton(
                              icon: const Icon(
                                Icons.delete,
                                color: Color(0xffDE6060),
                              ),
                              tooltip: "Delete Account",
                              onPressed: () {
                                _showDeleteDialog(
                                  title: "Delete Account?",
                                  content:
                                      "Are you sure you want to remove ${user['full_name']}? They will no longer be able to log in.",
                                  onConfirm: () {
                                    _deleteSystemAccount(
                                      user['id'],
                                      user['full_name'] ?? 'User',
                                    );
                                  },
                                );
                              },
                            ),
                      ),
                    ],
                  );
                }).toList(),
          ),
        );
      },
    );
  }

  // --- TABEL 2: TEAM PROFILES ---
  Widget _buildTeamProfilesTable(bool isMobile) {
    return StreamBuilder(
      stream: supabase
          .from('team_members')
          .stream(primaryKey: ['id'])
          .eq('manager_id', currentOwnerId!)
          .order('created_at'),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final members = snapshot.data!;
        if (members.isEmpty) return _emptyState("No team profiles added yet.");

        if (isMobile) {
          return Column(
            children:
                members.map((member) {
                  final bool isActive =
                      (member['status'] ?? 'Active') == 'Active';
                  return _buildMobileCard(
                    context: context,
                    name: member['name'],
                    photoUrl: member['photo_url'],
                    role: member['role'],
                    status: isActive ? "Active" : "Inactive",
                    isActive: isActive,
                    subtitle:
                        member['joined_date'] != null
                            ? 'Joined: ${dateFormat.format(DateTime.parse(member['joined_date']))}'
                            : '-',
                    roleBadgeBg: Colors.grey[100]!,
                    roleBadgeTxt: Colors.black87,
                    isMe: false,
                    onEdit: () {
                      showDialog(
                        context: context,
                        builder:
                            (context) => MemberDialog(
                              isMobile: isMobile,
                              initialData: member,
                              onSave: _addOrUpdateMember,
                            ),
                      );
                    },
                    onDelete: () {
                      _showDeleteDialog(
                        title: "Remove Profile?",
                        content:
                            "Are you sure you want to remove ${member['name']}?",
                        onConfirm: () => _deleteMember(member['id']),
                      );
                    },
                  );
                }).toList(),
          );
        }

        return _tableContainer(
          child: DataTable(
            horizontalMargin: 24,
            columnSpacing: 40,
            columns: [
              _headerColumn("NAME"),
              _headerColumn("ROLE"),
              _headerColumn("JOINED"),
              _headerColumn("STATUS"),
              const DataColumn(label: Text("")),
            ],
            rows:
                members.map((member) {
                  final bool isActive =
                      (member['status'] ?? 'Active') == 'Active';
                  return DataRow(
                    cells: [
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircleAvatar(
                              backgroundColor: Colors.grey[200],
                              backgroundImage:
                                  member['photo_url'] != null
                                      ? NetworkImage(member['photo_url'])
                                      : null,
                              child:
                                  member['photo_url'] == null
                                      ? Text(
                                        (member['name'] as String)[0]
                                            .toUpperCase(),
                                        style: const TextStyle(
                                          color: Colors.grey,
                                        ),
                                      )
                                      : null,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              member['name'],
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF000000),
                              ),
                            ),
                          ],
                        ),
                      ),
                      DataCell(
                        Text(
                          member['role'],
                          style: const TextStyle(color: Colors.black),
                        ),
                      ),
                      DataCell(
                        Text(
                          member['joined_date'] != null
                              ? dateFormat.format(
                                DateTime.parse(member['joined_date']),
                              )
                              : '-',
                          style: const TextStyle(color: Colors.black),
                        ),
                      ),
                      DataCell(
                        _statusBadge(
                          isActive ? "Active" : "Inactive",
                          isActive
                              ? const Color(0xffE6F7ED)
                              : const Color(0xffFEEBEB),
                          isActive ? const Color(0xff68B3A2) : Colors.red,
                        ),
                      ),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.grey),
                              tooltip: "Edit Member",
                              onPressed: () {
                                showDialog(
                                  context: context,
                                  builder:
                                      (context) => MemberDialog(
                                        isMobile: isMobile,
                                        initialData: member,
                                        onSave: _addOrUpdateMember,
                                      ),
                                );
                              },
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete,
                                color: Color(0xffDE6060),
                              ),
                              tooltip: "Remove Member",
                              onPressed: () {
                                _showDeleteDialog(
                                  title: "Remove Profile?",
                                  content:
                                      "Are you sure you want to remove ${member['name']} from the list?",
                                  onConfirm: () => _deleteMember(member['id']),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                }).toList(),
          ),
        );
      },
    );
  }

  Widget _buildMobileCard({
    required BuildContext context,
    required String name,
    required String role,
    required String status,
    required bool isActive,
    required String subtitle,
    required Color roleBadgeBg,
    required Color roleBadgeTxt,
    required bool isMe,
    String? photoUrl,
    VoidCallback? onEdit,
    required VoidCallback onDelete,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor:
                    photoUrl == null ? const Color(0xFFEEDAE5) : Colors.grey,
                backgroundImage:
                    photoUrl != null ? NetworkImage(photoUrl) : null,
                child:
                    photoUrl == null
                        ? const Icon(Icons.person, color: Color(0xffE673B2))
                        : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              _statusBadge(
                status,
                isActive ? const Color(0xffE6F7ED) : const Color(0xffFEEBEB),
                isActive ? const Color(0xff68B3A2) : Colors.red,
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _statusBadge(role, roleBadgeBg, roleBadgeTxt),
              Row(
                children: [
                  if (onEdit != null)
                    IconButton(
                      icon: const Icon(
                        Icons.edit,
                        size: 20,
                        color: Colors.grey,
                      ),
                      tooltip: "Edit Member",
                      onPressed: onEdit,
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(8),
                    ),
                  if (!isMe)
                    IconButton(
                      icon: const Icon(
                        Icons.delete,
                        size: 20,
                        color: Color(0xffDE6060),
                      ),
                      tooltip: "Remove Member",
                      onPressed: onDelete,
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(8),
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- HELPER WIDGETS ---
  // FIX 2: Menggunakan LayoutBuilder & ConstrainedBox agar background tabel FULL WIDTH
  Widget _tableContainer({required Widget child}) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12332C2C),
            blurRadius: 10,
            offset: Offset(0, 5),
          ),
        ],
      ),
      // LayoutBuilder allows us to know the parent width
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              // Forces the table background to be at least the width of the screen
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: child,
            ),
          );
        },
      ),
    );
  }

  DataColumn _headerColumn(String label) {
    return DataColumn(
      label: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
      ),
    );
  }

  Widget _statusBadge(String text, Color bgColor, Color txtColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text.toUpperCase().replaceAll('_', ' '),
        style: TextStyle(
          color: txtColor,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _emptyState(String message) {
    return Container(
      padding: const EdgeInsets.all(40),
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Center(
        child: Text(message, style: const TextStyle(color: Colors.grey)),
      ),
    );
  }

  Future<void> _showDeleteDialog({
    required String title,
    required String content,
    required VoidCallback onConfirm,
  }) async {
    await showDialog(
      context: context,
      builder: (context) {
        final isMobile = ResponsiveBreakpoints.of(context).isMobile;

        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding:
              isMobile
                  ? const EdgeInsets.symmetric(horizontal: 20, vertical: 24)
                  : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
          child: Container(
            padding: const EdgeInsets.all(24),
            width: 400,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: GoogleFonts.montserrat(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  content,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.montserrat(fontSize: 14),
                ),
                const SizedBox(height: 30),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xffD5D4DF),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      child: Text(
                        "CANCEL",
                        style: GoogleFonts.montserrat(
                          fontWeight: FontWeight.bold,
                          color: const Color(0xff5E5757),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        onConfirm();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xffDE6060),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      child: Text(
                        "DELETE",
                        style: GoogleFonts.montserrat(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// --- DIALOGS (SAMA SEPERTI SEBELUMNYA) ---

class SystemAccountDialog extends StatefulWidget {
  final bool isMobile;
  final Function({
    required String email,
    required String password,
    required String fullName,
  })
  onSave;

  const SystemAccountDialog({
    super.key,
    required this.isMobile,
    required this.onSave,
  });

  @override
  State<SystemAccountDialog> createState() => _SystemAccountDialogState();
}

class _SystemAccountDialogState extends State<SystemAccountDialog> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool get _isFormValid =>
      _nameController.text.isNotEmpty &&
      _emailController.text.isNotEmpty &&
      _passwordController.text.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding:
          widget.isMobile
              ? const EdgeInsets.symmetric(horizontal: 20, vertical: 24)
              : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),

      child: Container(
        padding: const EdgeInsets.all(24),
        width: widget.isMobile ? double.infinity : 500,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Add System Account",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 25),
                _buildLabel("FULL NAME"),
                TextFormField(
                  controller: _nameController,
                  onChanged: (_) => setState(() {}),
                  decoration: _inputDeco("e.g. Staff Internal"),
                  validator: (v) => v!.isEmpty ? "Required" : null,
                ),
                const SizedBox(height: 15),
                _buildLabel("EMAIL"),
                TextFormField(
                  controller: _emailController,
                  onChanged: (_) => setState(() {}),
                  decoration: _inputDeco("e.g. staff@company.com"),
                  validator: (v) => v!.isEmpty ? "Required" : null,
                ),
                const SizedBox(height: 15),
                _buildLabel("PASSWORD"),
                TextFormField(
                  controller: _passwordController,
                  onChanged: (_) => setState(() {}),
                  decoration: _inputDeco("******"),
                  validator: (v) => v!.isEmpty ? "Required" : null,
                ),
                const SizedBox(height: 30),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    _cancelButton(context),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: widget.isMobile ? 1 : 0,
                      child: ElevatedButton(
                        onPressed:
                            _isFormValid
                                ? () {
                                  if (_formKey.currentState!.validate()) {
                                    widget.onSave(
                                      email: _emailController.text,
                                      password: _passwordController.text,
                                      fullName: _nameController.text,
                                    );
                                  }
                                }
                                : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xffE673B2),
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: const Color(
                            0xffE673B2,
                          ).withValues(alpha: 0.5),
                          disabledForegroundColor: Colors.white.withValues(
                            alpha: 0.7,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 20,
                          ),
                        ),
                        child: const Text(
                          "CREATE",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String label) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Text(
      label,
      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
    ),
  );

  InputDecoration _inputDeco(String hint) => InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: const Color(0xffEFE8F3),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide.none,
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  );

  Widget _cancelButton(BuildContext context) {
    return ElevatedButton(
      onPressed: () => Navigator.pop(context),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xffD5D4DF),
        foregroundColor: const Color(0xff5E5757),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      ),
      child: const Text(
        "CANCEL",
        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
      ),
    );
  }
}

class MemberDialog extends StatefulWidget {
  final bool isMobile;
  final Map<String, dynamic>? initialData;
  final Function({
    String? id,
    required String name,
    required String role,
    required String status,
    required DateTime joinedDate,
  })
  onSave;

  const MemberDialog({
    super.key,
    required this.isMobile,
    this.initialData,
    required this.onSave,
  });

  @override
  State<MemberDialog> createState() => _MemberDialogState();
}

class _MemberDialogState extends State<MemberDialog> {
  late TextEditingController _nameController;
  late TextEditingController _roleController;
  String _status = 'Active';
  DateTime _joinedDate = DateTime.now();
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    final data = widget.initialData;
    _nameController = TextEditingController(text: data?['name'] ?? '');
    _roleController = TextEditingController(text: data?['role'] ?? '');
    if (data != null) {
      String dbStatus = data['status'] ?? 'Active';
      if (dbStatus != 'Active' && dbStatus != 'Inactive') {
        dbStatus = 'Active';
      }
      _status = dbStatus;

      if (data['joined_date'] != null) {
        _joinedDate = DateTime.parse(data['joined_date']);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding:
          widget.isMobile
              ? const EdgeInsets.symmetric(horizontal: 20, vertical: 24)
              : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      child: Container(
        padding: const EdgeInsets.all(24),
        width: widget.isMobile ? double.infinity : 500,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.initialData == null
                      ? "Add New Member"
                      : "Edit Member Profile",
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 25),
                _buildLabel("FULL NAME"),
                TextFormField(
                  controller: _nameController,
                  decoration: _inputDeco("e.g. Budi Santoso"),
                  validator: (v) => v!.isEmpty ? "Required" : null,
                ),
                const SizedBox(height: 15),
                _buildLabel("ROLE / JOB TITLE"),
                TextFormField(
                  controller: _roleController,
                  decoration: _inputDeco("e.g. Photographer, Driver"),
                  validator: (v) => v!.isEmpty ? "Required" : null,
                ),
                const SizedBox(height: 15),

                if (widget.isMobile) ...[
                  _buildLabel("JOINED DATE"),
                  _buildDateField(),
                  const SizedBox(height: 15),
                  _buildLabel("STATUS"),
                  _buildStatusDropdown(),
                ] else
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel("JOINED DATE"),
                            _buildDateField(),
                          ],
                        ),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel("STATUS"),
                            _buildStatusDropdown(),
                          ],
                        ),
                      ),
                    ],
                  ),

                const SizedBox(height: 30),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    _cancelButton(context),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: widget.isMobile ? 1 : 0,
                      child: ElevatedButton(
                        onPressed: () {
                          if (_formKey.currentState!.validate()) {
                            widget.onSave(
                              id: widget.initialData?['id'],
                              name: _nameController.text,
                              role: _roleController.text,
                              status: _status,
                              joinedDate: _joinedDate,
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xffE673B2),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 20,
                          ),
                        ),
                        child: const Text(
                          "SAVE",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDateField() {
    return DateTimeFormField(
      initialValue: _joinedDate,
      decoration: _inputDeco("Select Date").copyWith(
        suffixIcon: const Icon(
          Icons.calendar_today,
          size: 18,
          color: Color(0xffE673B2),
        ),
      ),
      mode: DateTimeFieldPickerMode.date,
      onChanged: (dt) {
        if (dt != null) setState(() => _joinedDate = dt);
      },
    );
  }

  Widget _buildStatusDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xffEFE8F3),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _status,
          isExpanded: true,
          items:
              ['Active', 'Inactive'].map((s) {
                return DropdownMenuItem(value: s, child: Text(s));
              }).toList(),
          onChanged: (v) => setState(() => _status = v!),
        ),
      ),
    );
  }

  Widget _buildLabel(String label) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Text(
      label,
      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
    ),
  );

  InputDecoration _inputDeco(String hint) => InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: const Color(0xffEFE8F3),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide.none,
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  );

  Widget _cancelButton(BuildContext context) {
    return ElevatedButton(
      onPressed: () => Navigator.pop(context),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xffD5D4DF),
        foregroundColor: const Color(0xff5E5757),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      ),
      child: const Text(
        "CANCEL",
        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
      ),
    );
  }
}
