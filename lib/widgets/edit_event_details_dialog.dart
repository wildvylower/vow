import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class EditEventDetailsDialog extends StatefulWidget {
  final Map<String, dynamic> projectData;
  const EditEventDetailsDialog({super.key, required this.projectData});

  @override
  State<EditEventDetailsDialog> createState() => _EditEventDetailsDialogState();
}

class _EditEventDetailsDialogState extends State<EditEventDetailsDialog> {
  final _ceremonyVenue = TextEditingController();
  final _ceremonyTime = TextEditingController();
  final _receptionVenue = TextEditingController();
  final _receptionTime = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _ceremonyVenue.text =
        widget.projectData['ceremony_venue'] ??
        widget.projectData['venue_location'] ??
        '';
    _ceremonyTime.text = widget.projectData['ceremony_time'] ?? '';
    _receptionVenue.text = widget.projectData['reception_venue'] ?? '';
    _receptionTime.text = widget.projectData['reception_time'] ?? '';
  }

  Future<void> _save() async {
    setState(() => _isLoading = true);
    try {
      await Supabase.instance.client
          .from('projects')
          .update({
            'ceremony_venue': _ceremonyVenue.text,
            'ceremony_time': _ceremonyTime.text,
            'reception_venue': _receptionVenue.text,
            'reception_time': _receptionTime.text,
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Edit Event Details",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            const Text(
              "Holy Matrimony / Akad",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            _input("Venue", _ceremonyVenue),
            const SizedBox(height: 10),
            _input("Time (e.g. 08:00 - 10:00)", _ceremonyTime),
            const SizedBox(height: 20),
            const Text(
              "Reception",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            _input("Venue", _receptionVenue),
            const SizedBox(height: 10),
            _input("Time (e.g. 11:00 - 13:00)", _receptionTime),
            const SizedBox(height: 20),
            Center(
              child: ElevatedButton(
                onPressed: _isLoading ? null : _save,
                child: const Text("SAVE CHANGES"),
              ),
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
