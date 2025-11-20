import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AddTeamToProjectDialog extends StatefulWidget {
  final String projectId;
  const AddTeamToProjectDialog({super.key, required this.projectId});

  @override
  State<AddTeamToProjectDialog> createState() => _AddTeamToProjectDialogState();
}

class _AddTeamToProjectDialogState extends State<AddTeamToProjectDialog> {
  String? selectedUserId;
  List<Map<String, dynamic>> allTeamMembers = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchTeam();
  }

  Future<void> _fetchTeam() async {
    // Ambil semua profil kecuali Client
    final res = await Supabase.instance.client
        .from('profiles')
        .select('id, full_name')
        .neq('role', 'client');

    if (mounted) {
      setState(() {
        allTeamMembers = List<Map<String, dynamic>>.from(res);
        isLoading = false;
      });
    }
  }

  Future<void> _save() async {
    if (selectedUserId == null) return;
    try {
      await Supabase.instance.client.from('project_members').insert({
        'project_id': widget.projectId,
        'user_id': selectedUserId,
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      // Abaikan error duplicate
      if (mounted) Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        padding: const EdgeInsets.all(20),
        width: 400,
        height: 250,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              "Add Team Member",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            isLoading
                ? const CircularProgressIndicator()
                : DropdownButtonFormField<String>(
                  hint: const Text("Select Member"),
                  value: selectedUserId,
                  items:
                      allTeamMembers
                          .map(
                            (m) => DropdownMenuItem(
                              value: m['id'] as String,
                              child: Text(m['full_name'] ?? 'Unknown'),
                            ),
                          )
                          .toList(),
                  onChanged: (val) => setState(() => selectedUserId = val),
                ),
            const SizedBox(height: 20),
            ElevatedButton(onPressed: _save, child: const Text("ADD")),
          ],
        ),
      ),
    );
  }
}
