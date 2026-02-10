import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:vow_web/Screen/login.dart';

class SuperAdminDashboard extends StatefulWidget {
  const SuperAdminDashboard({super.key});

  @override
  State<SuperAdminDashboard> createState() => _SuperAdminDashboardState();
}

class _SuperAdminDashboardState extends State<SuperAdminDashboard> {
  final _supabase = Supabase.instance.client;

  // Stream ke tabel profiles.
  // PENTING: Pastikan 'Replication' (Realtime) aktif untuk tabel 'profiles' di Supabase Dashboard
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
        title: Row(
          children: [
            Text(
              "SUPER ADMIN PANEL",
              style: GoogleFonts.montserrat(
                fontWeight: FontWeight.bold,
                color: const Color(0xffE673B2),
                fontSize: 18,
              ),
            ),
          ],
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
            // Header Section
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
                          color: Colors.black,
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
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 15,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(FontAwesomeIcons.plus, size: 16),
                    label: const Text("ADD NEW WO"),
                  ),
                ],
              ),
            ),

            // Grid Content
            Expanded(
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: _profilesStream,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final profiles = snapshot.data!;

                  if (profiles.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            FontAwesomeIcons.boxOpen,
                            size: 50,
                            color: Colors.grey[300],
                          ),
                          const SizedBox(height: 10),
                          const Text("No Wedding Organizers found."),
                        ],
                      ),
                    );
                  }

                  return SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: isMobile ? 20 : 50,
                      vertical: 10,
                    ),
                    child: ResponsiveGridView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: ResponsiveGridDelegate(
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

// Widget Kartu WO
class WOCard extends StatelessWidget {
  final String profileId;

  const WOCard({super.key, required this.profileId});

  Future<Map<String, dynamic>?> _fetchWODetails() async {
    // Menggunakan .select() biasa agar lebih ringan, View di database menangani join
    final data =
        await Supabase.instance.client
            .from('wo_analytics_view')
            .select()
            .eq('wo_id', profileId)
            .maybeSingle();
    return data;
  }

  Future<void> _sendEmail(String? email) async {
    if (email == null || email.isEmpty) return;
    final Uri url = Uri.parse('mailto:$email');
    if (!await launchUrl(url)) {
      debugPrint('Could not launch $url');
    }
  }

  String _formatDate(String? dateString) {
    if (dateString == null) return "-";
    try {
      final DateTime date = DateTime.parse(dateString);
      return "${date.day}/${date.month}/${date.year}";
    } catch (e) {
      return dateString;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _fetchWODetails(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Center(
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        }

        final woData = snapshot.data;
        // Handle jika data view belum ready (misal user baru dibuat tapi view belum update)
        if (woData == null) {
          return Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
            ),
            padding: const EdgeInsets.all(20),
            child: const Center(child: Text("Loading Info...")),
          );
        }

        final String companyName = woData['company_name'] ?? 'Unset Name';
        final String ownerName = woData['owner_name'] ?? 'Unknown';
        final String email = woData['email'] ?? '';
        final String? logoUrl = woData['logo_url'];
        final String createdDate = _formatDate(woData['account_created_at']);
        final String lastLoginDate = _formatDate(woData['last_sign_in_at']);

        return GestureDetector(
          onTap: () {
            showDialog(
              context: context,
              builder: (context) => WODetailDialog(woData: woData),
            );
          },
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  spreadRadius: 1,
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(10),
                        image:
                            logoUrl != null
                                ? DecorationImage(
                                  image: NetworkImage(logoUrl),
                                  fit: BoxFit.cover,
                                )
                                : null,
                      ),
                      child:
                          logoUrl == null
                              ? const Icon(
                                FontAwesomeIcons.building,
                                color: Colors.grey,
                                size: 20,
                              )
                              : null,
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            companyName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.montserrat(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Colors.black87,
                            ),
                          ),
                          Text(
                            ownerName,
                            style: GoogleFonts.montserrat(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.calendar_today,
                            size: 12,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(width: 5),
                          Text(
                            "Joined: $createdDate",
                            style: GoogleFonts.montserrat(
                              fontSize: 11,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.access_time,
                            size: 12,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(width: 5),
                          Text(
                            "Last Login: $lastLoginDate",
                            style: GoogleFonts.montserrat(
                              fontSize: 11,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _sendEmail(email),
                    icon: const Icon(Icons.email_outlined, size: 14),
                    label: Text(
                      "Contact",
                      style: GoogleFonts.montserrat(fontSize: 12),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xffE673B2),
                      side: const BorderSide(color: Color(0xffE673B2)),
                      visualDensity: VisualDensity.compact,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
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

// Widget Dialog Detail
class WODetailDialog extends StatelessWidget {
  final Map<String, dynamic> woData;
  const WODetailDialog({super.key, required this.woData});

  Future<void> _deleteAccount(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (context) => Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 40,
              vertical: 24,
            ),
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
                    "Delete Account?",
                    style: GoogleFonts.montserrat(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    "Are you sure you want to delete '${woData['company_name']}'?\nThis will remove the user, projects, and all related data.",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.montserrat(fontSize: 14),
                  ),
                  const SizedBox(height: 30),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      ElevatedButton(
                        onPressed: () => Navigator.pop(context, false),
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
                        onPressed: () => Navigator.pop(context, true),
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
          ),
    );

    if (confirm == true) {
      try {
        // PERBAIKAN: Menggunakan RPC (Fungsi SQL) untuk menghapus user secara tuntas
        await Supabase.instance.client.rpc(
          'delete_user_complete',
          params: {'target_user_id': woData['wo_id']},
        );

        if (context.mounted) {
          Navigator.pop(context); // Tutup Dialog
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Account and data successfully deleted"),
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text("Error deleting account: $e")));
        }
      }
    }
  }

  String _formatDate(String? dateString) {
    if (dateString == null) return "-";
    try {
      final DateTime date = DateTime.parse(dateString);
      return "${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute}";
    } catch (e) {
      return dateString;
    }
  }

  @override
  Widget build(BuildContext context) {
    final int projects = woData['total_projects'] ?? 0;
    final int teams = woData['total_team_members'] ?? 0;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      child: Container(
        padding: const EdgeInsets.all(30),
        width: 450,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              woData['company_name'] ?? "WO Details",
              style: GoogleFonts.montserrat(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 5),
            Text(
              woData['email'] ?? '-',
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 5),
            Text(
              "Last Active: ${_formatDate(woData['last_sign_in_at'])}",
              style: GoogleFonts.montserrat(fontSize: 12, color: Colors.green),
            ),
            const SizedBox(height: 30),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _statItem("Projects", projects.toString(), Colors.blue),
                _statItem("Teams", teams.toString(), Colors.orange),
              ],
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _deleteAccount(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xffFFEEEE),
                  foregroundColor: Colors.red,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
                icon: const Icon(Icons.delete_outline),
                label: const Text("DELETE ACCOUNT"),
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
        Text(
          value,
          style: GoogleFonts.montserrat(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.montserrat(fontSize: 12, color: Colors.grey),
        ),
      ],
    );
  }
}

// Modal Tambah WO Baru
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
    const String mySupabaseKey =
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImhwenVmaGpieXd4bmt6Y2dqcHNyIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjMzMDQxOTcsImV4cCI6MjA3ODg4MDE5N30.NmzK3ve9vdYIF8cg9uIXkGKioHUi4rovOnkOJpuNogU';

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

      final tempRestClient = PostgrestClient(
        '$mySupabaseUrl/rest/v1',
        headers: {
          'apikey': mySupabaseKey,
          'Authorization': 'Bearer $newUserToken',
        },
      );

      // Insert Profile
      await tempRestClient.from('profiles').upsert({
        'id': newUserId,
        'full_name': _ownerNameController.text.trim(),
        'role': 'MANAJEMEN_WO',
        'is_active': true,
        'email': _emailController.text.trim(),
      });

      // Insert Settings
      await tempRestClient.from('company_settings').insert({
        'owner_id': newUserId,
        'company_name': _companyNameController.text.trim(),
      });

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Wedding Organizer Account Created Successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        String msg = e.toString();
        if (msg.contains("User already registered")) {
          msg = "Email is already registered.";
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      child: Container(
        padding: const EdgeInsets.all(24),
        width: 500,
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
                "Register New WO",
                style: GoogleFonts.montserrat(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              _buildTextField(_companyNameController, "Company Name"),
              const SizedBox(height: 15),
              _buildTextField(_ownerNameController, "Owner Full Name"),
              const SizedBox(height: 15),
              _buildTextField(_emailController, "Email (Login)"),
              const SizedBox(height: 15),
              _buildTextField(_passwordController, "Password", obscure: true),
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
                    onPressed: _isLoading ? null : _registerWO,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xffE673B2),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    child:
                        _isLoading
                            ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                            : Text(
                              "REGISTER",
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
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label, {
    bool obscure = false,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      style: GoogleFonts.montserrat(),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.montserrat(color: Colors.grey),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      validator:
          (v) =>
              (v == null || v.isEmpty)
                  ? "Required"
                  : (obscure && v.length < 6 ? "Min 6 chars" : null),
    );
  }
}
