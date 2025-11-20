import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class VendorPage extends StatefulWidget {
  final String projectId; // Update: Terima Project ID
  const VendorPage({super.key, required this.projectId});

  @override
  State<VendorPage> createState() => _VendorPageState();
}

class _VendorPageState extends State<VendorPage> {
  // Fetch data JOIN: project_vendors -> vendors
  Future<List<Map<String, dynamic>>> _fetchProjectVendors() async {
    try {
      final response = await Supabase.instance.client
          .from('project_vendors')
          .select('*, vendors(*)') // Syntax Join Supabase
          .eq('project_id', widget.projectId);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching vendors: $e');
      return [];
    }
  }

  Future<void> _removeVendor(String vendorId) async {
    try {
      await Supabase.instance.client
          .from('project_vendors')
          .delete()
          .eq('project_id', widget.projectId)
          .eq('vendor_id', vendorId);
      setState(() {}); // Refresh UI
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Vendor removed.")));
    } catch (e) {
      print(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;

    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _fetchProjectVendors(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final vendorList = snapshot.data ?? [];

        if (vendorList.isEmpty) {
          return Container(
            padding: const EdgeInsets.only(top: 40),
            width: double.infinity,
            child: Column(
              children: [
                const Icon(
                  FontAwesomeIcons.boxOpen,
                  size: 50,
                  color: Colors.grey,
                ),
                const SizedBox(height: 10),
                Text(
                  "No vendors added yet.",
                  style: GoogleFonts.montserrat(color: Colors.grey),
                ),
              ],
            ),
          );
        }

        return SizedBox(
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final scaleFactor =
                  isMobile
                      ? 1.0
                      : (constraints.maxWidth / 1200).clamp(0.75, 1.0);
              return SingleChildScrollView(
                child: ResponsiveGridView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: ResponsiveGridDelegate(
                    minCrossAxisExtent: isMobile ? 300 : 350,
                    maxCrossAxisExtent: isMobile ? 400 : 500,
                    mainAxisSpacing: 15,
                    crossAxisSpacing: 15,
                    childAspectRatio: isMobile ? 1.4 : 1.6,
                  ),
                  shrinkWrap: true,
                  itemCount: vendorList.length,
                  itemBuilder: (context, index) {
                    final item = vendorList[index];
                    final vendorData = item['vendors'];
                    return VendorGridItem(
                      vendorData: vendorData,
                      notes: item['notes'],
                      onDelete: () => _removeVendor(vendorData['id']),
                      scale: scaleFactor,
                    );
                  },
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class VendorGridItem extends StatelessWidget {
  final Map<String, dynamic> vendorData;
  final String? notes;
  final VoidCallback onDelete;
  final double scale;

  const VendorGridItem({
    super.key,
    required this.vendorData,
    this.notes,
    required this.onDelete,
    required this.scale,
  });

  Future<void> _launchWA(String? phone) async {
    if (phone == null || phone.isEmpty) return;

    // Bersihkan nomor dari karakter non-angka
    String number = phone.replaceAll(RegExp(r'\D'), '');

    // Ubah 08 jadi 628
    if (number.startsWith('0')) {
      number = '62${number.substring(1)}';
    }

    final Uri url = Uri.parse("https://wa.me/$number");
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not launch $url');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10000000),
            spreadRadius: 0.3,
            blurRadius: 5,
            offset: Offset(1, 4),
          ),
        ],
      ),
      padding: EdgeInsets.all(16 * scale),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header (Nama & Kategori)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vendorData['name'] ?? 'Unknown',
                      style: GoogleFonts.montserrat(
                        fontSize: 16 * scale,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF333333),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      vendorData['category'] ?? '-',
                      style: TextStyle(
                        fontSize: 12 * scale,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton(
                icon: FaIcon(FontAwesomeIcons.ellipsis, size: 14 * scale),
                itemBuilder:
                    (ctx) => [
                      PopupMenuItem(
                        value: 'delete',
                        onTap: onDelete,
                        child: const Text(
                          "Remove",
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    ],
              ),
            ],
          ),
          SizedBox(height: 15 * scale),

          // Info Kontak
          _buildInfo("Contact", vendorData['contact_person'], scale),
          _buildInfo("Phone", vendorData['phone'], scale),
          _buildInfo("Email", vendorData['email'], scale),
          if (notes != null && notes!.isNotEmpty)
            _buildInfo("Note", notes, scale, isItalic: true),

          const Spacer(),

          // Tombol Aksi (WA & Email)
          Row(
            children: [
              // TOMBOL WHATSAPP (Update Disini)
              GestureDetector(
                onTap: () => _launchWA(vendorData['phone']),
                child: FaIcon(
                  FontAwesomeIcons.whatsapp,
                  size: 24 * scale,
                  color: const Color(0xFF25D366),
                ),
              ),
              SizedBox(width: 20 * scale),
              // Tombol Email (Opsional jika mau diaktifkan juga)
              GestureDetector(
                onTap: () {},
                child: FaIcon(
                  FontAwesomeIcons.envelope,
                  size: 24 * scale,
                  color: Colors.blue,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfo(
    String label,
    String? value,
    double scale, {
    bool isItalic = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: RichText(
        text: TextSpan(
          style: GoogleFonts.montserrat(
            fontSize: 12 * scale,
            color: const Color(0xFF666666),
          ),
          children: [
            TextSpan(
              text: "$label: ",
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            TextSpan(
              text: value ?? '-',
              style:
                  isItalic
                      ? const TextStyle(fontStyle: FontStyle.italic)
                      : null,
            ),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
