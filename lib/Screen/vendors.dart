import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:vow_web/widgets/header.dart';
import 'package:vow_web/main.dart'; // Pastikan path ke getActiveManagerId benar

class VendorsScreen extends StatefulWidget {
  const VendorsScreen({super.key});

  @override
  State<VendorsScreen> createState() => _VendorsScreenState();
}

class _VendorsScreenState extends State<VendorsScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final _supabase = Supabase.instance.client;

  List<Map<String, dynamic>> _allVendors = [];
  List<Map<String, dynamic>> _filteredVendors = [];
  bool _isLoading = true;

  String _searchQuery = "";
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchVendors();
  }

  Future<void> _fetchVendors() async {
    try {
      setState(() => _isLoading = true);

      final managerId = await getActiveManagerId();
      if (managerId.isEmpty) {
        setState(() => _isLoading = false);
        return;
      }

      // Mengambil data dari Supabase
      final data = await _supabase
          .from('vendors')
          .select()
          .eq('created_by', managerId) // Filter milik Manager
          .order('name', ascending: true);

      if (mounted) {
        setState(() {
          _allVendors = List<Map<String, dynamic>>.from(data);
          _applyFilter();
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error fetching vendors: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _applyFilter() {
    setState(() {
      _filteredVendors =
          _allVendors.where((vendor) {
            final name = (vendor['name'] ?? '').toString().toLowerCase();
            final category =
                (vendor['category'] ?? '').toString().toLowerCase();
            final cp =
                (vendor['contact_person'] ?? '').toString().toLowerCase();
            final query = _searchQuery.toLowerCase();

            return name.contains(query) ||
                category.contains(query) ||
                cp.contains(query);
          }).toList();
    });
  }

  Future<void> _showAddEditVendorDialog({Map<String, dynamic>? vendor}) async {
    final isEditing = vendor != null;

    // Init Controllers
    final nameController = TextEditingController(text: vendor?['name']);
    final categoryController = TextEditingController(text: vendor?['category']);
    final cpController = TextEditingController(text: vendor?['contact_person']);
    final phoneController = TextEditingController(text: vendor?['phone']);
    final emailController = TextEditingController(text: vendor?['email']);
    final addressController = TextEditingController(
      text: vendor?['address'],
    ); // Pastikan kolom address ada di DB
    final notesController = TextEditingController(text: vendor?['notes']);

    bool isSubmitting = false;

    await showDialog(
      context: context,
      builder:
          (context) => StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                title: Text(
                  isEditing ? "Edit Vendor" : "Add New Vendor",
                  style: GoogleFonts.montserrat(fontWeight: FontWeight.bold),
                ),
                content: SingleChildScrollView(
                  child: SizedBox(
                    width: 500,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildDialogTextField(nameController, "Vendor Name *"),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _buildDialogTextField(
                                categoryController,
                                "Category",
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _buildDialogTextField(
                                cpController,
                                "Contact Person",
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _buildDialogTextField(
                                phoneController,
                                "Phone / WhatsApp",
                                isNumber: true,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _buildDialogTextField(
                                emailController,
                                "Email",
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _buildDialogTextField(
                          addressController,
                          "Address",
                          maxLines: 2,
                        ),
                        const SizedBox(height: 10),
                        _buildDialogTextField(
                          notesController,
                          "Notes",
                          maxLines: 2,
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text(
                      "Cancel",
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xff917492),
                    ),
                    onPressed:
                        isSubmitting
                            ? null
                            : () async {
                              if (nameController.text.isEmpty) return;

                              setDialogState(() => isSubmitting = true);
                              try {
                                final managerId = await getActiveManagerId();

                                final dataToSave = {
                                  'name': nameController.text,
                                  'category': categoryController.text,
                                  'contact_person': cpController.text,
                                  'phone': phoneController.text,
                                  'email': emailController.text,
                                  'address': addressController.text,
                                  'notes': notesController.text,
                                  'created_by': managerId,
                                };

                                if (isEditing) {
                                  await _supabase
                                      .from('vendors')
                                      .update(dataToSave)
                                      .eq('id', vendor['id']);
                                } else {
                                  await _supabase
                                      .from('vendors')
                                      .insert(dataToSave);
                                }

                                if (mounted) Navigator.pop(context);
                                _fetchVendors(); // Refresh data
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      isEditing
                                          ? "Vendor updated"
                                          : "Vendor added",
                                    ),
                                  ),
                                );
                              } catch (e) {
                                debugPrint("Error saving vendor: $e");
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text("Error: $e")),
                                );
                              } finally {
                                setDialogState(() => isSubmitting = false);
                              }
                            },
                    child:
                        isSubmitting
                            ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                            : Text(
                              isEditing ? "Update" : "Save",
                              style: const TextStyle(color: Colors.white),
                            ),
                  ),
                ],
              );
            },
          ),
    );
  }

  Future<void> _deleteVendor(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text("Delete Vendor"),
            content: const Text("Are you sure? This action cannot be undone."),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("Cancel"),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text(
                  "Delete",
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
    );

    if (confirm == true) {
      try {
        await _supabase.from('vendors').delete().eq('id', id);
        _fetchVendors();
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text("Vendor deleted")));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text("Error: $e")));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final isTablet = ResponsiveBreakpoints.of(context).isTablet;
    final horizontalPadding = isMobile ? 20.0 : (isTablet ? 70.0 : 90.0);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SizedBox(
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final availableWidth = constraints.maxWidth;
              final scaleFactor =
                  isMobile ? 1.0 : (availableWidth / 1200).clamp(0.75, 1.0);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Header(scaffoldKey: _scaffoldKey),
                  SizedBox(height: isMobile ? 20 : 20 * scaleFactor),

                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                    ),
                    child: Text(
                      "Vendor Directory",
                      style: TextStyle(
                        fontSize: isMobile ? 28 : 28 * scaleFactor,
                        fontWeight: FontWeight.w500,
                        color: Colors.black,
                      ),
                    ),
                  ),
                  SizedBox(height: isMobile ? 20 : 20 * scaleFactor),

                  // Search & Add Button
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 45 * scaleFactor,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(5),
                              border: Border.all(
                                color: const Color(0xffBCBCCB),
                                width: 1,
                              ),
                            ),
                            child: TextField(
                              controller: _searchController,
                              onChanged: (value) {
                                _searchQuery = value;
                                _applyFilter();
                              },
                              style: TextStyle(fontSize: 14 * scaleFactor),
                              decoration: InputDecoration(
                                hintText: "Search vendor name, category...",
                                hintStyle: TextStyle(
                                  color: const Color(0xffBCBCCB),
                                  fontSize: 14 * scaleFactor,
                                ),
                                prefixIcon: Icon(
                                  Icons.search,
                                  size: 20 * scaleFactor,
                                  color: const Color(0xffBCBCCB),
                                ),
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(
                                  vertical: 10 * scaleFactor,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        ElevatedButton.icon(
                          onPressed: () => _showAddEditVendorDialog(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xff917492),
                            padding: EdgeInsets.symmetric(
                              horizontal: 20 * scaleFactor,
                              vertical: 12 * scaleFactor,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                          icon: Icon(
                            Icons.add,
                            color: Colors.white,
                            size: 18 * scaleFactor,
                          ),
                          label: Text(
                            "Add Vendor",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14 * scaleFactor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Table
                  Expanded(
                    child:
                        _isLoading
                            ? const Center(child: CircularProgressIndicator())
                            : Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: horizontalPadding,
                              ),
                              child: Container(
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: Colors.grey.shade300,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: SingleChildScrollView(
                                  scrollDirection: Axis.vertical,
                                  child: SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: ConstrainedBox(
                                      constraints: BoxConstraints(
                                        minWidth:
                                            availableWidth -
                                            (horizontalPadding * 2),
                                      ),
                                      child: DataTable(
                                        headingRowColor:
                                            MaterialStateProperty.all(
                                              const Color(0xffF799BB),
                                            ),
                                        columns: const [
                                          DataColumn(
                                            label: Text(
                                              'Vendor Name',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          DataColumn(
                                            label: Text(
                                              'Category',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          DataColumn(
                                            label: Text(
                                              'Contact Person',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          DataColumn(
                                            label: Text(
                                              'Phone',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          DataColumn(
                                            label: Text(
                                              'Email',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          DataColumn(
                                            label: Text(
                                              'Address',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          DataColumn(
                                            label: Text(
                                              'Actions',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                        rows:
                                            _filteredVendors.map((vendor) {
                                              return DataRow(
                                                cells: [
                                                  DataCell(
                                                    Text(
                                                      vendor['name'] ?? '',
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                  ),
                                                  DataCell(
                                                    Text(
                                                      vendor['category'] ?? '-',
                                                    ),
                                                  ),
                                                  DataCell(
                                                    Text(
                                                      vendor['contact_person'] ??
                                                          '-',
                                                    ),
                                                  ),
                                                  DataCell(
                                                    Text(
                                                      vendor['phone'] ?? '-',
                                                    ),
                                                  ),
                                                  DataCell(
                                                    Text(
                                                      vendor['email'] ?? '-',
                                                    ),
                                                  ),
                                                  DataCell(
                                                    Container(
                                                      width:
                                                          150, // Batasi lebar address agar tidak terlalu panjang
                                                      child: Text(
                                                        vendor['address'] ??
                                                            '-',
                                                        overflow:
                                                            TextOverflow
                                                                .ellipsis,
                                                        maxLines: 2,
                                                      ),
                                                    ),
                                                  ),
                                                  DataCell(
                                                    Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        IconButton(
                                                          icon: const Icon(
                                                            Icons.edit,
                                                            color: Colors.blue,
                                                            size: 20,
                                                          ),
                                                          onPressed:
                                                              () =>
                                                                  _showAddEditVendorDialog(
                                                                    vendor:
                                                                        vendor,
                                                                  ),
                                                          tooltip: 'Edit',
                                                        ),
                                                        IconButton(
                                                          icon: const Icon(
                                                            Icons.delete,
                                                            color: Colors.red,
                                                            size: 20,
                                                          ),
                                                          onPressed:
                                                              () =>
                                                                  _deleteVendor(
                                                                    vendor['id'],
                                                                  ),
                                                          tooltip: 'Delete',
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              );
                                            }).toList(),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                  ),
                  const SizedBox(height: 20),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildDialogTextField(
    TextEditingController controller,
    String label, {
    bool isNumber = false,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.phone : TextInputType.text,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        isDense: true,
      ),
    );
  }
}
