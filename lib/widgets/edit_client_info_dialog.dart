import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class EditClientInfoDialog extends StatefulWidget {
  final Map<String, dynamic> projectData;
  const EditClientInfoDialog({super.key, required this.projectData});

  @override
  State<EditClientInfoDialog> createState() => _EditClientInfoDialogState();
}

class _EditClientInfoDialogState extends State<EditClientInfoDialog> {
  final _groomName = TextEditingController();
  final _brideName = TextEditingController();
  final _groomParents = TextEditingController();
  final _brideParents = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _groomName.text = widget.projectData['groom_name'] ?? '';
    _brideName.text = widget.projectData['bride_name'] ?? '';
    _groomParents.text = widget.projectData['groom_parents'] ?? '';
    _brideParents.text = widget.projectData['bride_parents'] ?? '';
  }

  Future<void> _save() async {
    setState(() => _isLoading = true);
    try {
      await Supabase.instance.client
          .from('projects')
          .update({
            'groom_name': _groomName.text,
            'bride_name': _brideName.text,
            'groom_parents': _groomParents.text,
            'bride_parents': _brideParents.text,
          })
          .eq('id', widget.projectData['id']);

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: 500,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Edit Client Information",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(child: _input("Groom Name", _groomName)),
                const SizedBox(width: 10),
                Expanded(child: _input("Bride Name", _brideName)),
              ],
            ),
            const SizedBox(height: 10),
            _input("Groom Parents", _groomParents),
            const SizedBox(height: 10),
            _input("Bride Parents", _brideParents),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _isLoading ? null : _save,
              child: const Text("SAVE CHANGES"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _input(String label, TextEditingController ctrl) {
    return TextField(
      controller: ctrl,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    );
  }
}
