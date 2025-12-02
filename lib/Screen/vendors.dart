import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter_data_table/flutter_data_table.dart';
import 'package:google_fonts/google_fonts.dart';

// Widget imports
import 'package:vow_web/widgets/header.dart';
import 'package:vow_web/main.dart';
import 'package:vow_web/widgets/addButton.dart';
import 'package:vow_web/models/vendorTable.dart';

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

  // State Role
  String _userRole = 'MANAJEMEN_WO'; // Default

  @override
  void initState() {
    super.initState();
    _fetchUserRole(); // Ambil role dulu
    _fetchVendors();
  }

  Future<void> _fetchUserRole() async {
    final user = _supabase.auth.currentUser;
    if (user != null) {
      final data =
          await _supabase
              .from('profiles')
              .select('role')
              .eq('id', user.id)
              .maybeSingle();
      if (mounted && data != null) {
        setState(() {
          _userRole = data['role'] ?? 'MANAJEMEN_WO';
        });
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchVendors() async {
    try {
      setState(() => _isLoading = true);
      final managerId = await getActiveManagerId();
      if (managerId.isEmpty) {
        setState(() => _isLoading = false);
        return;
      }

      final data = await _supabase
          .from('vendors')
          .select()
          .eq('created_by', managerId)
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

  Future<void> _openVendorDialog({Map<String, dynamic>? vendor}) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => VendorFormDialog(vendor: vendor),
    );

    if (result == true) {
      _fetchVendors();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    // Cek Permission
    final bool canEdit = _userRole != 'TIM_INTERNAL_WO';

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
              final horizontalPadding =
                  isMobile ? 20.0 : (availableWidth < 800 ? 70.0 : 90.0);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Header(scaffoldKey: _scaffoldKey),
                  SizedBox(height: isMobile ? 20 : 20 * scaleFactor),

                  // Title
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                    ),
                    child: Text(
                      "Vendors",
                      style: TextStyle(
                        fontSize: isMobile ? 28 : 28 * scaleFactor,
                        fontWeight: FontWeight.bold,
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
                        // Tampilkan tombol Add hanya jika BUKAN Tim Internal
                        if (canEdit) ...[
                          const SizedBox(width: 16),
                          addVendor(scaleFactor, isMobile),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  Expanded(
                    child:
                        _isLoading
                            ? const Center(child: CircularProgressIndicator())
                            : Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: horizontalPadding,
                              ),
                              // Pass permission flag ke table builder
                              child: vendorTable(
                                scaleFactor,
                                isMobile,
                                canEdit,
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

  Widget vendorTable(double scale, bool isMobile, bool canEdit) {
    final columnModel = getVendorColumnList(scale);
    final rowData = getVendorTableData(
      context: context,
      effectiveScale: scale,
      vendorData: _filteredVendors,
      // Jika tidak punya akses edit, kirim null agar tombol hilang
      onEdit:
          canEdit
              ? (item) {
                _openVendorDialog(vendor: item);
              }
              : null,
      onDelete:
          canEdit
              ? (item) {
                _deleteVendor(item['id']);
              }
              : null,
    );

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xffA0A0A0), width: 1),
        borderRadius: BorderRadius.circular(8),
        color: Colors.white,
      ),
      clipBehavior: Clip.hardEdge,
      child: FlutterDataTable(
        columnModel: columnModel,
        headerHeight: 50,
        tableDecoration: BoxDecoration(borderRadius: BorderRadius.circular(8)),
        rowsData: rowData,
        colors: RowColor(color1: Colors.white, color2: Colors.white),
      ),
    );
  }

  Widget addVendor(double scale, bool isMobile) {
    return CustomButton(
      label: 'Add Vendor',
      icon: FontAwesomeIcons.plus,
      onPressed: () async {
        _openVendorDialog();
      },
      scale: scale,
      isMobile: isMobile,
    );
  }
}

// --- FORM DIALOG (Tetap sama) ---
class VendorFormDialog extends StatefulWidget {
  final Map<String, dynamic>? vendor;

  const VendorFormDialog({super.key, this.vendor});

  @override
  State<VendorFormDialog> createState() => _VendorFormDialogState();
}

class _VendorFormDialogState extends State<VendorFormDialog> {
  final _supabase = Supabase.instance.client;

  late TextEditingController nameController;
  late TextEditingController cpController;
  late TextEditingController phoneController;
  late TextEditingController emailController;
  late TextEditingController addressController;
  late TextEditingController notesController;

  List<String> _categoryOptions = [];
  String? _selectedCategory;
  bool _loadingCategories = true;

  bool isSubmitting = false;
  bool get isEditing => widget.vendor != null;

  @override
  void initState() {
    super.initState();
    _fetchCategories();

    nameController = TextEditingController(text: widget.vendor?['name']);
    cpController = TextEditingController(
      text: widget.vendor?['contact_person'],
    );
    phoneController = TextEditingController(text: widget.vendor?['phone']);
    emailController = TextEditingController(text: widget.vendor?['email']);
    addressController = TextEditingController(text: widget.vendor?['address']);
    notesController = TextEditingController(text: widget.vendor?['notes']);

    if (widget.vendor != null) {
      _selectedCategory = widget.vendor!['category'];
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    cpController.dispose();
    phoneController.dispose();
    emailController.dispose();
    addressController.dispose();
    notesController.dispose();
    super.dispose();
  }

  Future<void> _fetchCategories() async {
    try {
      final List<String> presetCategories = [
        'VENUE',
        'MC',
        'MUSIC & ENTERTAINMENT',
        'MUA',
        'ATTIRE',
        'DECORATION',
        'PHOTO - VIDEO',
        'SOUNDSYSTEM - LIGHTNING',
        'EQUIPMENT',
        'CATERING',
        'WEDDING ORGANIZER',
        'WEDDING CAR',
        'SOUVENIR',
        'KAMAR HOTEL',
        'EFFECT',
        'PHOTOBOOTH',
      ];

      final response = await _supabase.from('vendors').select('category');

      if (mounted) {
        setState(() {
          final Set<String> uniqueCats = {};
          uniqueCats.addAll(presetCategories);
          for (var item in response) {
            if (item['category'] != null) {
              uniqueCats.add(item['category'] as String);
            }
          }
          _categoryOptions = uniqueCats.toList()..sort();
          _loadingCategories = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching categories: $e');
      if (mounted) {
        setState(() {
          _categoryOptions = [
            'VENUE',
            'MC',
            'MUSIC & ENTERTAINMENT',
            'MUA',
            'ATTIRE',
            'DECORATION',
            'PHOTO - VIDEO',
            'SOUNDSYSTEM - LIGHTNING',
            'EQUIPMENT',
            'CATERING',
            'WEDDING ORGANIZER',
            'WEDDING CAR',
            'SOUVENIR',
            'KAMAR HOTEL',
            'EFFECT',
            'PHOTOBOOTH',
          ]..sort();
          _loadingCategories = false;
        });
      }
    }
  }

  Future<void> _saveVendor() async {
    if (nameController.text.isEmpty) return;

    if (_selectedCategory == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Please select a category")));
      return;
    }

    setState(() => isSubmitting = true);
    try {
      final managerId = await getActiveManagerId();

      final dataToSave = {
        'name': nameController.text,
        'contact_person': cpController.text,
        'phone': phoneController.text,
        'category': _selectedCategory,
        'email': emailController.text,
        'address': addressController.text,
        'notes': notesController.text,
        'created_by': managerId,
      };

      if (isEditing) {
        await _supabase
            .from('vendors')
            .update(dataToSave)
            .eq('id', widget.vendor!['id']);
      } else {
        await _supabase.from('vendors').insert(dataToSave);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isEditing ? "Vendor updated" : "Vendor added"),
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      debugPrint("Error saving vendor: $e");
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    } finally {
      if (mounted) setState(() => isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = MediaQuery.of(context).size.width;
        final scale = isMobile ? 1.0 : (availableWidth / 1200).clamp(0.75, 1.0);

        return Dialog(
          insetPadding:
              isMobile
                  ? EdgeInsets.zero
                  : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
          child: Container(
            padding: EdgeInsets.all(20 * scale),
            width: isMobile ? double.infinity : 600 * scale,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius:
                  isMobile ? BorderRadius.zero : BorderRadius.circular(20),
            ),
            child: SafeArea(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child:
                          isEditing
                              ? _labelText('Edit Vendor', scale)
                              : _labelText('Add New Vendor', scale),
                    ),
                    const SizedBox(height: 30),
                    _labelText('VENDOR NAME', scale),
                    const SizedBox(height: 5),
                    _inputText(nameController, 'Input Vendor Name', scale),
                    const SizedBox(height: 20),
                    _labelText('CATEGORY', scale),
                    const SizedBox(height: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xffEFE8F3),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: DropdownButtonHideUnderline(
                        child:
                            _loadingCategories
                                ? const Center(
                                  child: SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                )
                                : DropdownButton<String>(
                                  value: _selectedCategory,
                                  hint: Text(
                                    "Select Category",
                                    style: TextStyle(
                                      color: Colors.grey,
                                      fontSize: 14 * scale,
                                    ),
                                  ),
                                  isExpanded: true,
                                  icon: const Icon(
                                    Icons.arrow_drop_down,
                                    color: Color(0xff917492),
                                  ),
                                  items:
                                      _categoryOptions.map((String category) {
                                        return DropdownMenuItem<String>(
                                          value: category,
                                          child: Text(
                                            category,
                                            style: TextStyle(
                                              fontSize: 14 * scale,
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                  onChanged: (String? newValue) {
                                    setState(() {
                                      _selectedCategory = newValue;
                                    });
                                  },
                                ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    _labelText('CONTACT PERSON', scale),
                    const SizedBox(height: 5),
                    _inputText(cpController, 'Contact Person Name', scale),
                    const SizedBox(height: 20),
                    _labelText('VENDOR CONTACTS', scale),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Expanded(
                          child: _inputText(
                            emailController,
                            'example@gmail.com',
                            scale,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _inputText(phoneController, '+62', scale),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _labelText('ADDRESS', scale),
                    const SizedBox(height: 5),
                    _inputText(addressController, 'Input Address', scale),
                    const SizedBox(height: 20),
                    _labelText('NOTES', scale),
                    const SizedBox(height: 5),
                    _inputText(notesController, 'Input Notes', scale),
                    const SizedBox(height: 30),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        ElevatedButton(
                          onPressed: () => Navigator.pop(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xffD5D4DF),
                            padding: EdgeInsets.symmetric(
                              vertical: 16 * scale,
                              horizontal: 24 * scale,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                          child: const Text(
                            'CANCEL',
                            style: TextStyle(color: Color(0xff5E5757)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton(
                          onPressed: isSubmitting ? null : _saveVendor,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xffE673B2),
                            padding: EdgeInsets.symmetric(
                              vertical: 16 * scale,
                              horizontal: 24 * scale,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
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
                                  : const Text(
                                    'SAVE',
                                    style: TextStyle(color: Colors.white),
                                  ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _labelText(String text, double scale) {
    return Text(
      text,
      style: TextStyle(fontSize: 14 * scale, color: Colors.black),
    );
  }

  Widget _inputText(
    TextEditingController controller,
    String hintText,
    double scale,
  ) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(color: Colors.grey, fontSize: 14 * scale),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        filled: true,
        fillColor: const Color(0xffEFE8F3),
      ),
    );
  }
}
