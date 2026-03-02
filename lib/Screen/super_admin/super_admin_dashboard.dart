import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:vow_web/Screen/login.dart';
import 'package:vow_web/Screen/super_admin/woDetails.dart';
import 'package:vow_web/Screen/super_admin/woDetails.dart'; 

class SuperAdminDashboard extends StatefulWidget {
  const SuperAdminDashboard({super.key});

  @override
  State<SuperAdminDashboard> createState() => _SuperAdminDashboardState();
}

class _SuperAdminDashboardState extends State<SuperAdminDashboard> {
  final _supabase = Supabase.instance.client;
  late final Stream<List<Map<String, dynamic>>> _profilesStream;

  @override
  void initState() {
    super.initState();
    _profilesStream = _supabase
        .from('profiles')
        .stream(primaryKey: ['id'])
        .eq('role', 'MANAJEMEN_WO')
        .order('created_at');
  }

  Future<void> _logout() async {
    await _supabase.auth.signOut();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const Login()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final scaleFactor = isMobile ? 1.0 : 0.9;

    return Scaffold(
      backgroundColor: const Color(0xffF9F9F9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        title: Text(
          "SUPER ADMIN PANEL",
          style: GoogleFonts.montserrat(
            fontWeight: FontWeight.bold,
            color: const Color(0xffE673B2),
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _logout,
            icon: const Icon(Icons.logout, color: Colors.grey),
            tooltip: "Logout",
          ),
          const SizedBox(width: 20),
        ],
      ),
      body: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isMobile ? 20 : 50,
                vertical: 30,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'WO Management',
                        style: GoogleFonts.montserrat(
                          fontSize: 28 * scaleFactor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Manage all registered Wedding Organizers',
                        style: GoogleFonts.montserrat(
                          fontSize: 14 * scaleFactor,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (context) => const AddWOModal(),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xffE673B2),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: const Icon(FontAwesomeIcons.plus, size: 16),
                    label: const Text("ADD NEW WO"),
                  ),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: _profilesStream,
                builder: (context, snapshot) {
                  if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));
                  if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                  final profiles = snapshot.data!;
                  if (profiles.isEmpty) return const Center(child: Text("No Wedding Organizers found."));

                  return SingleChildScrollView(
                    padding: EdgeInsets.symmetric(horizontal: isMobile ? 20 : 50, vertical: 10),
                    child: ResponsiveGridView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const ResponsiveGridDelegate(
                        minCrossAxisExtent: 320,
                        maxCrossAxisExtent: 420,
                        mainAxisSpacing: 20,
                        crossAxisSpacing: 20,
                        childAspectRatio: 1.3,
                      ),
                      shrinkWrap: true,
                      itemCount: profiles.length,
                      itemBuilder: (context, index) {
                        return WOCard(profileId: profiles[index]['id']);
                      },
                    ),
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

class WOCard extends StatelessWidget {
  final String profileId;
  const WOCard({super.key, required this.profileId});

  Future<Map<String, dynamic>?> _fetchWODetails() async {
    return await Supabase.instance.client
        .from('wo_analytics_view')
        .select()
        .eq('wo_id', profileId)
        .maybeSingle();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _fetchWODetails(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final woData = snapshot.data!;

        return GestureDetector(
          onTap: () => showDialog(context: context, builder: (context) => WODetailDialog(woData: woData)),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha :0.05), blurRadius: 10, offset: const Offset(0, 4))],
            ),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 50, height: 50,
                      decoration: BoxDecoration(
                        color: Colors.grey[100], borderRadius: BorderRadius.circular(10),
                        image: woData['logo_url'] != null ? DecorationImage(image: NetworkImage(woData['logo_url']), fit: BoxFit.cover) : null,
                      ),
                      child: woData['logo_url'] == null ? const Icon(FontAwesomeIcons.building, color: Colors.grey) : null,
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(woData['company_name'] ?? 'Unset Name', style: GoogleFonts.montserrat(fontWeight: FontWeight.bold, fontSize: 16), maxLines: 1),
                          Text(woData['owner_name'] ?? 'Unknown', style: GoogleFonts.montserrat(fontSize: 12, color: Colors.grey[600])),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => showDialog(context: context, builder: (context) => WODetailDialog(woData: woData)),
                    style: OutlinedButton.styleFrom(foregroundColor: const Color(0xffE673B2), side: const BorderSide(color: Color(0xffE673B2))),
                    child: const Text("View Summary"),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class WODetailDialog extends StatelessWidget {
  final Map<String, dynamic> woData;
  const WODetailDialog({super.key, required this.woData});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        decoration : BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        padding: const EdgeInsets.all(30),
        width: 450,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(woData['company_name'] ?? "Details", style: GoogleFonts.montserrat(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Text(woData['email'] ?? '-', style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _statItem("Projects", woData['total_projects'].toString(), Colors.blue),
                _statItem("Teams", woData['total_team_members'].toString(), Colors.orange),
              ],
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (context) => WODetailsScreen(woData: woData)));
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xffE673B2),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.arrow_forward_rounded),
                label: const Text("GO TO WO DETAILS"),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: GoogleFonts.montserrat(fontSize: 24, fontWeight: FontWeight.bold, color: color)),
        Text(label, style: GoogleFonts.montserrat(fontSize: 12, color: Colors.grey)),
      ],
    );
  }
}

class AddWOModal extends StatefulWidget {
  const AddWOModal({super.key});
  @override
  State<AddWOModal> createState() => _AddWOModalState();
}

class _AddWOModalState extends State<AddWOModal> {
  final _formKey = GlobalKey<FormState>();
  final _companyNameController = TextEditingController();
  final _ownerNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;

  Future<void> _registerWO() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    const String mySupabaseUrl = 'https://hpzufhjbywxnkzcgjpsr.supabase.co';
    const String mySupabaseKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImhwenVmaGpieXd4bmt6Y2dqcHNyIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjMzMDQxOTcsImV4cCI6MjA3ODg4MDE5N30.NmzK3ve9vdYIF8cg9uIXkGKioHUi4rovOnkOJpuNogU';

    try {
      final url = Uri.parse('$mySupabaseUrl/auth/v1/signup');
      final response = await http.post(
        url,
        headers: {'apikey': mySupabaseKey, 'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': _emailController.text.trim(),
          'password': _passwordController.text.trim(),
        }),
      );

      if (response.statusCode != 200) throw jsonDecode(response.body)['msg'] ?? "Failed to create account";

      final responseData = jsonDecode(response.body);
      final newUserId = responseData['id'] ?? responseData['user']['id'];
      final newUserToken = responseData['access_token'];

      final tempRestClient = PostgrestClient('$mySupabaseUrl/rest/v1', headers: {'apikey': mySupabaseKey, 'Authorization': 'Bearer $newUserToken'});

      await tempRestClient.from('profiles').upsert({'id': newUserId, 'full_name': _ownerNameController.text.trim(), 'role': 'MANAJEMEN_WO', 'is_active': true, 'email': _emailController.text.trim()});
      await tempRestClient.from('company_settings').insert({'owner_id': newUserId, 'company_name': _companyNameController.text.trim()});

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Account Created Successfully'), backgroundColor: Colors.green));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        padding: const EdgeInsets.all(24), width: 500,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("Register New WO", style: GoogleFonts.montserrat(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              _buildField(_companyNameController, "Company Name"),
              _buildField(_ownerNameController, "Owner Name"),
              _buildField(_emailController, "Email"),
              _buildField(_passwordController, "Password", obscure: true),
              const SizedBox(height: 30),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(onPressed: () => Navigator.pop(context), child: const Text("CANCEL")),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _registerWO,
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xffE673B2), foregroundColor: Colors.white),
                    child: _isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text("REGISTER"),
                  ),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField(TextEditingController controller, String label, {bool obscure = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextFormField(
        controller: controller, obscureText: obscure,
        decoration: InputDecoration(labelText: label, border: OutlineInputBorder(borderRadius: BorderRadius.circular(8))),
        validator: (v) => (v == null || v.isEmpty) ? "Required" : null,
      ),
    );
  }
}