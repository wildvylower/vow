import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vow_web/main.dart'; // Pastikan import getActiveManagerId ada

class AddTeamToProjectDialog extends StatefulWidget {
  final String projectId;
  const AddTeamToProjectDialog({super.key, required this.projectId});

  @override
  State<AddTeamToProjectDialog> createState() => _AddTeamToProjectDialogState();
}

class _AddTeamToProjectDialogState extends State<AddTeamToProjectDialog> {
  String? selectedMemberId;
  List<Map<String, dynamic>> allTeamMembers = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchTeam();
  }

  Future<void> _fetchTeam() async {
    final managerId = await getActiveManagerId();
    if (managerId.isEmpty) {
      setState(() => isLoading = false);
      return;
    }

    // 1. Ambil daftar staff dari tabel 'team_members'
    final res = await Supabase.instance.client
        .from('team_members')
        .select('id, name')
        .eq('manager_id', managerId)
        .eq('status', 'Active') // Hanya ambil staff yang aktif
        .order('name');

    if (mounted) {
      setState(() {
        allTeamMembers = List<Map<String, dynamic>>.from(res);
        isLoading = false;
      });
    }
  }

  Future<void> _save() async {
    if (selectedMemberId == null) return;
    try {
      // 2. Simpan ke tabel relasi 'project_members'
      // Pastikan kolom di DB bernama 'member_id'
      await Supabase.instance.client.from('project_members').insert({
        'project_id': widget.projectId,
        'member_id': selectedMemberId,
      });

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      debugPrint("Error adding team: $e");
      // Abaikan jika error duplikat, tutup saja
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
                  hint: const Text("Select Crew / Staff"),
                  value: selectedMemberId,
                  items:
                      allTeamMembers.map((m) {
                        return DropdownMenuItem(
                          value: m['id'] as String,
                          child: Text(m['name'] ?? 'Unknown'),
                        );
                      }).toList(),
                  onChanged: (val) => setState(() => selectedMemberId = val),
                  decoration: InputDecoration(
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xffE673B2),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 30,
                  vertical: 15,
                ),
              ),
              child: const Text("ADD TO PROJECT"),
            ),
          ],
        ),
      ),
    );
  }
}
