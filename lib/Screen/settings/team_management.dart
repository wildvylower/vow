import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:date_field/date_field.dart';

class TeamManagement extends StatefulWidget {
  const TeamManagement({super.key});

  @override
  State<TeamManagement> createState() => _TeamManagementState();
}

class _TeamManagementState extends State<TeamManagement> {
  final supabase = Supabase.instance.client;
  final dateFormat = DateFormat('dd MMM yyyy');

  String? currentOwnerId; // ID Manager Pemilik Data
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchOwnerId();
  }

  // --- 1. LOGIKA ISOLASI (PENTING) ---
  Future<void> _fetchOwnerId() async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) return;

      // Ambil data user yang login
      final userData =
          await supabase
              .from('profiles')
              .select('id, role, manager_id')
              .eq('id', user.id)
              .single();

      setState(() {
        if (userData['role'] == 'MANAJEMEN_WO') {
          // Jika saya Manager, sayalah Owner-nya
          currentOwnerId = userData['id'];
        } else {
          // Jika saya Tim, Owner-nya adalah Manager saya
          currentOwnerId = userData['manager_id'];
        }
        isLoading = false;
      });
    } catch (e) {
      debugPrint("Error fetching owner ID: $e");
      setState(() => isLoading = false);
    }
  }

  // --- ACTIONS: TEAM MEMBERS (PROFILES) ---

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
        'manager_id': currentOwnerId, // ISOLASI: Disimpan atas nama Manager
        'name': name,
        'role': role,
        'status': status,
        'joined_date': joinedDate.toIso8601String(),
      };

      if (id == null) {
        // Create
        await supabase.from('team_members').insert(data);
        if (mounted)
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text("Member added!")));
      } else {
        // Update
        await supabase.from('team_members').update(data).eq('id', id);
        if (mounted)
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text("Member updated!")));
      }
      setState(() {}); // Refresh UI
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  Future<void> _deleteMember(String id) async {
    try {
      await supabase.from('team_members').delete().eq('id', id);
      setState(() {}); // Refresh UI
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Member deleted!")));
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;

    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // Jika Owner ID gagal didapat (misal akun tim belum dilink ke manager)
    if (currentOwnerId == null) {
      return const Scaffold(
        body: Center(
          child: Text("Error: No Company/Manager linked to this account."),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xffF4F7FE),
      appBar:
          isMobile
              ? AppBar(
                title: Text(
                  "Team Management",
                  style: GoogleFonts.montserrat(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                backgroundColor: Colors.white,
                elevation: 0,
                iconTheme: const IconThemeData(color: Colors.black),
              )
              : null,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isMobile) ...[
              Text(
                "Team Management",
                style: GoogleFonts.montserrat(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xff2B3674),
                ),
              ),
              const SizedBox(height: 30),
            ],

            // --- SECTION 1: SYSTEM ACCOUNTS (LOGIN USERS) ---
            _buildSectionHeader(
              "System Accounts",
              "Users with login access to this company",
            ),
            const SizedBox(height: 15),
            _buildAccountsTable(isMobile),

            const SizedBox(height: 40),

            // --- SECTION 2: TEAM PROFILES (NON-LOGIN) ---
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: _buildSectionHeader(
                    "Team Profiles",
                    "Staff members (Non-login) for this company",
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder:
                          (context) => MemberDialog(
                            isMobile: isMobile,
                            onSave: _addOrUpdateMember,
                          ),
                    );
                  },
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text("Add Member"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xffE673B2),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            _buildMembersTable(isMobile),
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
          style: GoogleFonts.montserrat(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: const Color(0xff2B3674),
          ),
        ),
        Text(
          subtitle,
          style: GoogleFonts.montserrat(fontSize: 14, color: Colors.grey),
        ),
      ],
    );
  }

  // --- TABEL 1: SYSTEM ACCOUNTS ---
  // Menampilkan Akun Manager + Akun Tim Internal milik Manager tersebut
  Widget _buildAccountsTable(bool isMobile) {
    return FutureBuilder(
      future: supabase
          .from('profiles')
          .select()
          // LOGIKA FILTER: Ambil user yang ID-nya ownerID ATAU manager_id-nya ownerID
          .or('id.eq.$currentOwnerId,manager_id.eq.$currentOwnerId')
          .order('created_at'),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        final users = snapshot.data as List<dynamic>;

        return Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: DataTable(
            horizontalMargin: 24,
            columnSpacing: 20,
            columns: [
              DataColumn(
                label: Text(
                  "Email / ID",
                  style: GoogleFonts.montserrat(
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                  ),
                ),
              ),
              DataColumn(
                label: Text(
                  "Role",
                  style: GoogleFonts.montserrat(
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                  ),
                ),
              ),
            ],
            rows:
                users.map((user) {
                  return DataRow(
                    cells: [
                      DataCell(
                        Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: const Color(
                                0xffE673B2,
                              ).withOpacity(0.1),
                              child: const Icon(
                                Icons.person,
                                color: Color(0xffE673B2),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    user['full_name'] ?? 'User',
                                    style: GoogleFonts.montserrat(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    // Email tidak ada di tabel public.profiles default supabase auth
                                    // Kita pakai ID pendek atau nama saja
                                    'ID: ${user['id'].toString().substring(0, 6)}...',
                                    style: GoogleFonts.montserrat(
                                      fontSize: 12,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color:
                                (user['role'] == 'MANAJEMEN_WO')
                                    ? Colors.purple.withOpacity(0.1)
                                    : Colors.blue.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            (user['role'] ?? '-').toString().replaceAll(
                              '_',
                              ' ',
                            ),
                            style: GoogleFonts.montserrat(
                              color:
                                  (user['role'] == 'MANAJEMEN_WO')
                                      ? Colors.purple
                                      : Colors.blue,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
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

  // --- TABEL 2: TEAM MEMBERS (Isolasi by manager_id) ---
  Widget _buildMembersTable(bool isMobile) {
    return StreamBuilder(
      stream: supabase
          .from('team_members')
          .stream(primaryKey: ['id'])
          .eq('manager_id', currentOwnerId!) // FILTER ISOLASI
          .order('created_at'),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        final members = snapshot.data!;

        if (members.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(40),
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Center(
              child: Text(
                "No profiles added yet.",
                style: GoogleFonts.montserrat(color: Colors.grey),
              ),
            ),
          );
        }

        return Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: MediaQuery.of(context).size.width - 48,
              ),
              child: DataTable(
                horizontalMargin: 24,
                columnSpacing: 30,
                headingRowHeight: 60,
                dataRowMinHeight: 70,
                dataRowMaxHeight: 70,
                columns: [
                  DataColumn(
                    label: Text(
                      "NAME",
                      style: GoogleFonts.montserrat(
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      "ROLE / JOB",
                      style: GoogleFonts.montserrat(
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      "JOINED DATE",
                      style: GoogleFonts.montserrat(
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      "STATUS",
                      style: GoogleFonts.montserrat(
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                  const DataColumn(
                    label: Text(
                      "ACTIONS",
                      style: TextStyle(color: Colors.transparent),
                    ),
                  ),
                ],
                rows:
                    members.map((member) {
                      bool isActive =
                          (member['status'] ?? 'Active') == 'Active';
                      return DataRow(
                        cells: [
                          // Name & Photo
                          DataCell(
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 20,
                                  backgroundImage:
                                      member['photo_url'] != null
                                          ? NetworkImage(member['photo_url'])
                                          : null,
                                  backgroundColor: Colors.grey[200],
                                  child:
                                      member['photo_url'] == null
                                          ? Text(
                                            member['name'][0].toUpperCase(),
                                            style: const TextStyle(
                                              color: Colors.grey,
                                            ),
                                          )
                                          : null,
                                ),
                                const SizedBox(width: 15),
                                Text(
                                  member['name'],
                                  style: GoogleFonts.montserrat(
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xff2B3674),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          DataCell(
                            Text(
                              member['role'],
                              style: GoogleFonts.montserrat(
                                color: Colors.black87,
                              ),
                            ),
                          ),
                          DataCell(
                            Text(
                              member['joined_date'] != null
                                  ? dateFormat.format(
                                    DateTime.parse(member['joined_date']),
                                  )
                                  : '-',
                              style: GoogleFonts.montserrat(
                                color: Colors.black87,
                              ),
                            ),
                          ),
                          DataCell(
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    isActive
                                        ? const Color(0xffE6F7ED)
                                        : const Color(0xffFEEBEB),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isActive
                                        ? Icons.check_circle
                                        : Icons.cancel,
                                    size: 14,
                                    color: isActive ? Colors.green : Colors.red,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    isActive ? "Active" : "Inactive",
                                    style: GoogleFonts.montserrat(
                                      color:
                                          isActive ? Colors.green : Colors.red,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          DataCell(
                            Row(
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.edit,
                                    size: 20,
                                    color: Colors.grey,
                                  ),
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
                                    size: 20,
                                    color: Color(0xffDE6060),
                                  ),
                                  onPressed: () {
                                    showDialog(
                                      context: context,
                                      builder:
                                          (ctx) => AlertDialog(
                                            title: const Text("Remove Member?"),
                                            content: Text(
                                              "Are you sure you want to remove ${member['name']} from the profile list?",
                                            ),
                                            actions: [
                                              TextButton(
                                                onPressed:
                                                    () => Navigator.pop(ctx),
                                                child: const Text("Cancel"),
                                              ),
                                              TextButton(
                                                onPressed: () {
                                                  Navigator.pop(ctx);
                                                  _deleteMember(member['id']);
                                                },
                                                child: const Text(
                                                  "Remove",
                                                  style: TextStyle(
                                                    color: Colors.red,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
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
            ),
          ),
        );
      },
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
      _status = data['status'] ?? 'Active';
      if (data['joined_date'] != null) {
        _joinedDate = DateTime.parse(data['joined_date']);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding:
          widget.isMobile
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(24),
        width: widget.isMobile ? double.infinity : 500,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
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
                style: GoogleFonts.montserrat(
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

              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel("JOINED DATE"),
                        DateTimeFormField(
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
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel("STATUS"),
                        Container(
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
                                    return DropdownMenuItem(
                                      value: s,
                                      child: Text(s),
                                    );
                                  }).toList(),
                              onChanged: (v) => setState(() => _status = v!),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 30),

              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xffD5D4DF),
                      foregroundColor: const Color(0xff5E5757),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 20,
                      ),
                    ),
                    child: Text(
                      "CANCEL",
                      style: GoogleFonts.montserrat(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: () {
                      if (_formKey.currentState!.validate()) {
                        widget.onSave(
                          id: widget.initialData?['id'],
                          name: _nameController.text,
                          role: _roleController.text,
                          status: _status,
                          joinedDate: _joinedDate,
                        );
                        Navigator.pop(context);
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
                    child: Text(
                      "SAVE PROFILE",
                      style: GoogleFonts.montserrat(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String label) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Text(
      label,
      style: GoogleFonts.montserrat(fontSize: 12, fontWeight: FontWeight.w600),
    ),
  );

  InputDecoration _inputDeco(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: const Color(0xffEFE8F3),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide.none,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    );
  }
}
