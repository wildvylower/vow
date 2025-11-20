import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class TeamManagementPage extends StatefulWidget {
  const TeamManagementPage({super.key});

  @override
  State<TeamManagementPage> createState() => _TeamManagementPageState();
}

class _TeamManagementPageState extends State<TeamManagementPage> {
  // Stream list member (kecuali client)
  final _teamStream = Supabase.instance.client
      .from('profiles')
      .stream(primaryKey: ['id'])
      .neq('role', 'client')
      // PERBAIKAN: Ganti 'created_at' (tidak ada) dengan 'full_name'
      .order('full_name', ascending: true);

  // Fungsi Tambah Member
  Future<void> _addTeamMember(
    String email,
    String name,
    String pass,
    String role,
  ) async {
    try {
      await Supabase.instance.client.rpc(
        'create_team_member',
        params: {
          'email_input': email,
          'password_input': pass,
          'full_name_input': name,
          'role_input': role,
        },
      );
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Member Added!")));
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "Team Management",
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            ElevatedButton(
              onPressed: () => _showAddDialog(),
              child: const Text("+ Add New"),
            ),
          ],
        ),
        const SizedBox(height: 20),

        Expanded(
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: _teamStream,
            builder: (context, snapshot) {
              // PENANGANAN ERROR: Agar tidak loading selamanya jika ada masalah
              if (snapshot.hasError) {
                return Center(
                  child: Text("Error loading team: ${snapshot.error}"),
                );
              }

              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final users = snapshot.data!;

              if (users.isEmpty) {
                return const Center(child: Text("No team members found."));
              }

              return ListView.builder(
                itemCount: users.length,
                itemBuilder: (context, index) {
                  final user = users[index];
                  final bool isManager =
                      user['role'] == 'MANAJEMEN_WO'; // Cek apakah dia Manager

                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor:
                            isManager
                                ? const Color(0xff917492)
                                : Colors.blue, // Pembeda warna
                        child: Text(
                          (user['full_name'] ?? 'U')[0].toUpperCase(),
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                      title: Text(user['full_name'] ?? 'No Name'),
                      subtitle: Text(user['role'] ?? '-'),

                      // LOGIKA PROTEKSI TOMBOL DELETE
                      trailing:
                          isManager
                              ? null // Jika Manager, tombol hapus hilang
                              : IconButton(
                                icon: const Icon(
                                  Icons.delete,
                                  color: Colors.red,
                                ),
                                onPressed: () {
                                  // Logika hapus member (Coming Soon / Implementasi Delete)
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        "Fitur delete member akan datang",
                                      ),
                                    ),
                                  );
                                },
                              ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  void _showAddDialog() {
    // ... Kode Dialog Add Member Anda (bisa gunakan template dialog sebelumnya) ...
    // Untuk sementara bisa kosongkan atau copy dari dialog Add Client
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text("Add Team Member"),
            content: const Text(
              "Gunakan desain dialog 'Add New Team Member Modal.png' di sini.",
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Close"),
              ),
            ],
          ),
    );
  }
}
