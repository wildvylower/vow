import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CompanySettingsPage extends StatefulWidget {
  const CompanySettingsPage({super.key});

  @override
  State<CompanySettingsPage> createState() => _CompanySettingsPageState();
}

class _CompanySettingsPageState extends State<CompanySettingsPage> {
  final _companyNameCtrl = TextEditingController();
  final _bankInfoCtrl = TextEditingController();
  final _footerCtrl = TextEditingController();
  String? _settingsId;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final data =
          await Supabase.instance.client
              .from('company_settings')
              .select()
              .maybeSingle();
      if (data != null) {
        setState(() {
          _settingsId = data['id'];
          _companyNameCtrl.text = data['company_name'] ?? '';
          _bankInfoCtrl.text = data['invoice_bank_details'] ?? '';
          _footerCtrl.text = data['invoice_footer_notes'] ?? '';
        });
      }
    } catch (e) {
      print(e);
    }
  }

  Future<void> _save() async {
    final data = {
      'company_name': _companyNameCtrl.text,
      'invoice_bank_details': _bankInfoCtrl.text,
      'invoice_footer_notes': _footerCtrl.text,
    };

    if (_settingsId == null) {
      await Supabase.instance.client.from('company_settings').insert(data);
    } else {
      await Supabase.instance.client
          .from('company_settings')
          .update(data)
          .eq('id', _settingsId!);
    }
    if (mounted)
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Company Info Saved!")));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Company Settings",
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 30),
        const Text("Company Name"),
        TextField(controller: _companyNameCtrl),
        const SizedBox(height: 20),
        const Text("Bank Info (for Invoice)"),
        TextField(controller: _bankInfoCtrl),
        const SizedBox(height: 20),
        const Text("Invoice Footnotes"),
        TextField(controller: _footerCtrl, maxLines: 3),
        const SizedBox(height: 30),
        ElevatedButton(onPressed: _save, child: const Text("SAVE CHANGES")),
      ],
    );
  }
}
