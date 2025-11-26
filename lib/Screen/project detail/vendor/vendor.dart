import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vow_web/widgets/vendorNavigator.dart'; // Import untuk akses enum filterVendor

class VendorPage extends StatefulWidget {
  final String projectId;
  final String searchQuery; // Terima Search dari Parent
  final filterVendor filter; // Terima Filter dari Parent

  const VendorPage({
    super.key,
    required this.projectId,
    required this.searchQuery,
    required this.filter,
  });

  @override
  State<VendorPage> createState() => _VendorPageState();
}

class _VendorPageState extends State<VendorPage> {
  final supabase = Supabase.instance.client;

  // Hapus Vendor
  Future<void> _removeVendor(String vendorId) async {
    try {
      await supabase.from('project_vendors').delete().match({
        'project_id': widget.projectId,
        'vendor_id': vendorId,
      });

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Vendor removed.")));
      }
    } catch (e) {
      debugPrint('Error deleting vendor: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;

    // Menggunakan StreamBuilder untuk memantau tabel relasi project_vendors
    // Ini ringan karena hanya memantau ID, bukan data besar
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: supabase
          .from('project_vendors')
          .stream(primaryKey: ['project_id', 'vendor_id'])
          .eq('project_id', widget.projectId)
          .map((data) => List<Map<String, dynamic>>.from(data)),
      builder: (context, snapshot) {
        // 1. Handle Loading & Error Stream
        if (snapshot.hasError) return Text('Error: ${snapshot.error}');
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final projectVendors = snapshot.data ?? [];
        if (projectVendors.isEmpty) return _buildEmptyState();

        // 2. Ambil Detail Vendor Berdasarkan ID
        // Kita kumpulkan semua vendor_id
        final vendorIds = projectVendors.map((e) => e['vendor_id']).toList();

        // Gunakan FutureBuilder untuk fetch detail data vendor
        // Future ini akan dipanggil ulang jika list ID berubah (misal ada add/remove)
        return FutureBuilder(
          future: supabase.from('vendors').select().inFilter('id', vendorIds),
          builder: (context, vendorSnapshot) {
            if (!vendorSnapshot.hasData)
              return const Center(child: CircularProgressIndicator());

            final vendors = List<Map<String, dynamic>>.from(
              vendorSnapshot.data as List,
            );

            // 3. LOGIKA FILTERING LOKAL (Anti-Freeze)
            // Kita filter list yang SUDAH didownload di memori
            final filteredList =
                vendors.where((v) {
                  // Filter Search (Case Insensitive)
                  final name = (v['name'] ?? '').toString().toLowerCase();
                  final matchesSearch = name.contains(
                    widget.searchQuery.toLowerCase(),
                  );

                  // Filter Kategori
                  bool matchesCategory = true;
                  if (widget.filter != filterVendor.noFilter) {
                    final cat = (v['category'] ?? '').toString().toLowerCase();
                    // Mapping enum ke string database (pastikan string di DB cocok, misal 'catering')
                    String targetCat = widget.filter.name.toLowerCase();
                    // Handling khusus jika nama enum beda dengan DB, tapi biasanya sama
                    if (widget.filter == filterVendor.others && cat == 'other')
                      targetCat = 'other';

                    matchesCategory = cat.contains(targetCat);
                  }

                  return matchesSearch && matchesCategory;
                }).toList();

            if (filteredList.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Text(
                    "No vendors match your search.",
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              );
            }

            // 4. Render Grid
            return SizedBox(
              width: double.infinity,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final scaleFactor =
                      isMobile
                          ? 1.0
                          : (constraints.maxWidth / 1200).clamp(0.75, 1.0);

                  return ResponsiveGridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    shrinkWrap: true,
                    gridDelegate: ResponsiveGridDelegate(
                      minCrossAxisExtent: isMobile ? 300 : 350,
                      maxCrossAxisExtent: isMobile ? 400 : 500,
                      mainAxisSpacing: 15,
                      crossAxisSpacing: 15,
                      childAspectRatio: isMobile ? 1.4 : 1.6,
                    ),
                    itemCount: filteredList.length,
                    itemBuilder: (context, index) {
                      final vendorData = filteredList[index];

                      // Ambil notes dari data relasi awal
                      final relasi = projectVendors.firstWhere(
                        (pv) => pv['vendor_id'] == vendorData['id'],
                        orElse: () => {},
                      );

                      return VendorGridItem(
                        vendorData: vendorData,
                        notes: relasi['notes'],
                        onDelete: () => _removeVendor(vendorData['id']),
                        scale: scaleFactor,
                      );
                    },
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.only(top: 40),
      width: double.infinity,
      child: Column(
        children: [
          const Icon(FontAwesomeIcons.boxOpen, size: 50, color: Colors.grey),
          const SizedBox(height: 10),
          Text(
            "No vendors added yet.",
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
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
    String number = phone.replaceAll(RegExp(r'\D'), '');
    if (number.startsWith('0')) number = '62${number.substring(1)}';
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child:
                    Text(
                      vendorData['name'] ?? 'Unknown',
                      style: TextStyle(
                        fontSize: 16 * scale,
                        fontWeight: FontWeight.bold,
                        color:  Colors.black,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),),
                    Container(
                    margin: EdgeInsets.symmetric(horizontal: 10 * scale),
                    padding: EdgeInsets.symmetric(
                      horizontal: 8 * scale,
                      vertical: 4 * scale,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xffE673B2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      vendorData['category'] ?? '-',
                      style: TextStyle(
                        fontSize: 12 * scale,
                        color: Colors.white,
                      ),
                    ),
                  ),
              
              PopupMenuButton(
                color: Colors.white,
                icon: FaIcon(FontAwesomeIcons.ellipsis, size: 14 * scale),
                itemBuilder:
                    (ctx) => [
                      PopupMenuItem(
                        value: 'delete',
                        onTap: onDelete,
                        child: const Text(
                          "Remove",
                          style: TextStyle(color: Colors.black),
                        ),
                      ),
                    ],
              ),
            ],
          ),
          SizedBox(height: 15 * scale),
          _buildInfo("Contact", vendorData['contact_person'], scale),
          _buildInfo("Phone", vendorData['phone'], scale),
          _buildInfo("Email", vendorData['email'], scale),
          if (notes != null && notes!.isNotEmpty)
            _buildInfo("Note", notes, scale, isItalic: true),
          const Spacer(),
          Row(
            children: [
              GestureDetector(
                onTap: () => _launchWA(vendorData['phone']),
                child: FaIcon(
                  FontAwesomeIcons.whatsapp,
                  size: 24 * scale,
                  color: const Color(0xFF25D366),
                ),
              ),
              SizedBox(width: 20 * scale),
               FaIcon(
                FontAwesomeIcons.envelope,
                size: 24 * scale,
                color: Colors.blue,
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
            fontSize: 14 * scale,
            color: Colors.black,
          ),
          children: [
            TextSpan(
              text: "$label: ",
              style:  GoogleFonts.montserrat(fontWeight: FontWeight.w600),
            ),
            TextSpan(
              text: value ?? '-',
              style:
                  isItalic
                      ? GoogleFonts.montserrat(fontStyle: FontStyle.italic)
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
