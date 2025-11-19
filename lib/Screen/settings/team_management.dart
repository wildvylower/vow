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
      .neq('role', 'client') // Jangan tampilkan client di sini
      .order('created_at');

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
              if (!snapshot.hasData)
                return const Center(child: CircularProgressIndicator());
              final users = snapshot.data!;

              return ListView.builder(
                itemCount: users.length,
                itemBuilder: (context, index) {
                  final user = users[index];
                  return ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.person)),
                    title: Text(user['full_name'] ?? 'No Name'),
                    subtitle: Text(user['role'] ?? '-'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () {
                        // Tambahkan logika delete user jika perlu (butuh RPC admin juga)
                      },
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
    // Implementasi Dialog Input (Nama, Email, Pass, Role)
    // Panggil _addTeamMember saat Save.
    // Gunakan kode dialog yang mirip dengan Add Client sebelumnya.
  }
}
