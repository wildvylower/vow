import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vow_web/widgets/vendorNavigator.dart'; 
import 'package:vow_web/widgets/vendorPopUp.dart'; 

class VendorPage extends StatefulWidget {
  final String projectId;
  final String searchQuery;
  final filterVendor filter;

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
  String _userRole = 'TIM_INTERNAL_WO';

  // utk simpan koneksi live ke table di supabase

  Stream<List<Map<String, dynamic>>>? _vendorStream;

  @override
  void initState() {
    super.initState();
    _fetchUserRole();
    _initStream(); 
  }

  // listen ke perubahan data agar bs auto refresh
  void _initStream() {
    setState(() {
      _vendorStream = supabase
          .from('project_vendors')
          .stream(primaryKey: ['project_id', 'vendor_id'])
          .eq('project_id', widget.projectId);
    });
  }
  //fetch user role
  Future<void> _fetchUserRole() async {
    final user = supabase.auth.currentUser;
    if (user != null) {
      final data =
          await supabase
              .from('profiles')
              .select('role')
              .eq('id', user.id)
              .maybeSingle();
      if (mounted && data != null) {
        setState(() {
          _userRole = data['role'] ?? 'TIM_INTERNAL_WO';
        });
      }
    }
  }

  //remove vendor
  Future<void> _removeVendor(String vendorId) async {
    try {
      await supabase.from('project_vendors').delete().match({
        'project_id': widget.projectId,
        'vendor_id': vendorId,
      });

      // refresh stream 
      _initStream();

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Vendor removed.")));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  //llaunch wa
  Future<void> _launchWA(String? phone) async {
    if (phone == null || phone.isEmpty) return;
    String number = phone.replaceAll(
      RegExp(r'\D'),
      '',
    );//hapus karakter non angka
    final url = Uri.parse("https://wa.me/$number");
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  // laun email
  Future<void> _launchEmail(String? email) async {
    if (email == null || email.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Email not available")));
      return;
    }

    final Uri emailLaunchUri = Uri(scheme: 'mailto', path: email);

    if (await canLaunchUrl(emailLaunchUri)) {
      await launchUrl(emailLaunchUri);
    }
  }

  @override
  Widget build(BuildContext context) {
    // cek role manager
    final bool isManager = _userRole == 'MANAJEMEN_WO';

    return StreamBuilder(
      stream:
          _vendorStream, //supaya bs auto refresh 
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator()); // kl data blm ada loading dl
        }

        // ambil data project vendor
        final projectVendors = snapshot.data!;
        final vendorIds =
            projectVendors.map((e) => e['vendor_id'] as String).toList(); 

        if (vendorIds.isEmpty) {
          return Center(
            child: Text(
              "No vendors added yet.",
              style: GoogleFonts.montserrat(color: Colors.grey),
            ),
          );
        }

        // ambil data vendor global berdasarkan id sesuai dengan project vendor 
        return FutureBuilder(
          future: supabase
              .from('vendors')
              .select()
              .filter('id', 'in', vendorIds)
              .order('name'),
          builder: (context, vendorSnap) {
            if (!vendorSnap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            var vendors = List<Map<String, dynamic>>.from(vendorSnap.data!);

            // filter seacrch 
            vendors =
                vendors.where((v) {
                  // search
                  final name = (v['name'] ?? '').toString().toLowerCase();
                  final cat = (v['category'] ?? '').toString().toLowerCase();
                  final query = widget.searchQuery.toLowerCase();
                  final matchSearch =
                      name.contains(query) || cat.contains(query);

                  // filter dropdown 
                  bool matchFilter = true;
                  if (widget.filter != filterVendor.noFilter) {
                    final filterStr = widget.filter.name.toLowerCase();
                    // kategori others
                    if (filterStr == 'others') {
                      matchFilter =
                          !['venue', 'catering', 'decoration'].contains(cat); //kl bukan venue dll
                    } else {
                      matchFilter = cat == filterStr;
                    }
                  }
                  return matchSearch && matchFilter;
                }).toList();

            if (vendors.isEmpty) {
              return Center(
                child: Text(
                  "No vendors match your filter.",
                  style: GoogleFonts.montserrat(color: Colors.grey),
                ),
              );
            }

            
            return LayoutBuilder(
              builder: (context, constraints) {
                final isMobile = ResponsiveBreakpoints.of(context).isMobile;
                final availableWidth = constraints.maxWidth;
                final scaleFactor =
                    isMobile ? 1.0 : (availableWidth / 1200).clamp(0.75, 1.0);

                //pakai gridview agar responsive
                return GridView.builder(
                  padding: const EdgeInsets.only(bottom: 20),
                  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: isMobile ? 500 : 450 * scaleFactor,
                    mainAxisExtent: 180 * scaleFactor,
                    crossAxisSpacing: 15 * scaleFactor,
                    mainAxisSpacing: 15 * scaleFactor,
                  ),
                  itemCount: vendors.length,
                  itemBuilder: (context, index) {
                    return _buildVendorCard(
                      vendors[index],
                      scaleFactor,
                      isManager,
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }


//template vendor card
  Widget _buildVendorCard(
    Map<String, dynamic> vendorData,
    double scale,
    bool isManager,
  ) {
    return GestureDetector(
      onTap: () {
        showDialog(
          context: context,
          builder: (context) => VendorDetailPopup(vendorData: vendorData),
        );
      },
      child: Container(
        padding: EdgeInsets.all(16 * scale),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xffE0E0E0)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha :0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // image vendor 
            Container(
              width: 100 * scale,
              height: 100 * scale,
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(8),
                image: const DecorationImage(
                  image: AssetImage('images/vendor.png'), 
                  fit: BoxFit.cover,
                ),
              ),
            ),
            SizedBox(width: 16 * scale),

            // vendor info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          vendorData['name'] ?? 'Vendor Name',
                          style: GoogleFonts.montserrat(
                            fontSize: 16 * scale,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      
                    ],
                  ),

                  SizedBox(height: 6 * scale),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xffE673B2).withValues(alpha :0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      (vendorData['category'] ?? '-').toString().toUpperCase(),
                      style: GoogleFonts.montserrat(
                        fontSize: 10 * scale,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xffE673B2),
                      ),
                    ),
                  ),

                  SizedBox(height: 10 * scale),

                  _buildInfo(
                    FontAwesomeIcons.user,
                    vendorData['contact_person'],
                    scale,
                  ),
                  SizedBox(height: 4 * scale),
                  _buildInfo(
                    FontAwesomeIcons.envelope,
                    vendorData['email'],
                    scale,
                  ),

                  SizedBox(height: 8 * scale),

                  // notes
                  Text(
                    vendorData['notes'] ?? 'No notes.',
                    style: GoogleFonts.montserrat(
                      fontSize: 11 * scale,
                      color: Colors.grey,
                      fontStyle: FontStyle.italic,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

            // cp dan delete button
            Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (isManager) //yg bs delete hanya manager
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: const Icon(Icons.delete, color: Color(0xffDE6060), size: 18),
                          tooltip: "Remove Vendor",
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder:
                                  (ctx) => Dialog(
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
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Center(
                                            child: Text(
                                              "Remove Vendor?",
                                              style: GoogleFonts.montserrat(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 16,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 30),
                                          
                                          RichText(
                                            text: TextSpan(
                                              style: GoogleFonts.montserrat(
                                                fontSize: 14,
                                                color: Colors.black87,
                                              ),
                                              children: [
                                                const TextSpan(
                                                  text:
                                                      "Are you sure you want to remove ",
                                                ),
                                                TextSpan(
                                                  text:
                                                      vendorData['name'] ??
                                                      'this vendor',
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                                const TextSpan(
                                                  text: " from this project?",
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 30),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.end,
                                            children: [
                                              ElevatedButton(
                                                onPressed:
                                                    () => Navigator.pop(ctx),
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: const Color(
                                                    0xffD5D4DF,
                                                  ),
                                                  foregroundColor: const Color(
                                                    0xff5E5757,
                                                  ),
                                                  elevation: 0,
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 24,
                                                        vertical: 20,
                                                      ),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          5,
                                                        ),
                                                  ),
                                                ),
                                                child: Text(
                                                  "CANCEL",
                                                  style: GoogleFonts.montserrat(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              ElevatedButton(
                                                onPressed: () {
                                                  Navigator.pop(ctx);
                                                  _removeVendor(
                                                    vendorData['id'],
                                                  );
                                                },
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: const Color(
                                                    0xffDE6060,
                                                  ),
                                                  foregroundColor: Colors.white,
                                                  elevation: 0,
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 24,
                                                        vertical: 20,
                                                      ),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          5,
                                                        ),
                                                  ),
                                                ),
                                                child: Text(
                                                  "REMOVE",
                                                  style: GoogleFonts.montserrat(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 12,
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
                          },

                        ),
                Spacer(),
                GestureDetector(
                  onTap: () => _launchWA(vendorData['phone']),
                  child: FaIcon(
                    FontAwesomeIcons.whatsapp,
                    size: 20 * scale,
                    color: const Color(0xFF25D366),
                  ),
                ),
                SizedBox(height: 12 * scale),
                GestureDetector(
                  onTap: () => _launchEmail(vendorData['email']),
                  child: FaIcon(
                    FontAwesomeIcons.envelope,
                    size: 20 * scale,
                    color: const Color(0xffE673B2),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

// template info row
  Widget _buildInfo(IconData icon, String? value, double scale) {
    return Row(
      children: [
        FaIcon(icon, size: 12 * scale, color: Colors.grey),
        SizedBox(width: 6 * scale),
        Expanded(
          child: Text(
            value ?? '-',
            style: GoogleFonts.montserrat(
              fontSize: 12 * scale,
              color: Colors.black87,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
