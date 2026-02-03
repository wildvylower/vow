import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vow_web/widgets/header.dart';
import 'package:vow_web/widgets/addButton.dart';
import 'package:vow_web/widgets/vendorPopUp.dart';
import 'package:phone_form_field/phone_form_field.dart';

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
  String _userRole = 'TIM_INTERNAL_WO';

  @override
  void initState() {
    super.initState();
    _fetchUserRole();
    _fetchVendors();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
//function utk fetch user role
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
          _userRole = data['role'] ?? 'TIM_INTERNAL_WO';
        });
      }
    }
  }

//funtion utk fetch vendors
  Future<void> _fetchVendors() async {
    try {
      setState(() => _isLoading = true);
      final user = _supabase.auth.currentUser;
      if (user == null) return;
      //caritau dl managernya
      final profile =
          await _supabase
              .from('profiles')
              .select('id, role, manager_id')
              .eq('id', user.id)
              .single();
      final managerId =
          profile['role'] == 'MANAJEMEN_WO'
              ? profile['id']
              : profile['manager_id'];

      if (managerId == null) {
        setState(() => _isLoading = false);
        return;
      }
      //ambil data vendors berdasarkan manager_id
      final data = await _supabase
          .from('vendors')
          .select()
          .eq('owner_id', managerId)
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

//utk search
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

//delete vendor
  Future<void> _deleteVendor(String id, String name) async {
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
                    "Delete Vendor?",
                    style: GoogleFonts.montserrat(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    "Are you sure you want to delete '$name'?",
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
                        onPressed: () => Navigator.pop(context, true), //kirim nilai true ke confirm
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
//kl confirm true, delete
    if (confirm == true) {
      try {
        await _supabase.from('vendors').delete().eq('id', id);
        _fetchVendors();
        if (mounted)
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text("Vendor deleted")));
      } catch (e) {
        if (mounted)
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

//open vendor form dialog
  Future<void> _openVendorDialog({Map<String, dynamic>? vendor}) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => VendorFormDialog(vendor: vendor),
    );
    if (result == true) _fetchVendors();
  }
//launch email vendor
  Future<void> _launchEmail(String? email) async {
    if (email == null || email.isEmpty) return;
    final Uri uri = Uri(scheme: 'mailto', path: email);
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }
//launch wa vendor
  Future<void> _launchWA(String? phone) async {
    if (phone == null || phone.isEmpty) return;
    String number = phone.replaceAll(RegExp(r'\D'), '');
    final url = Uri.parse("https://wa.me/$number");
    if (await canLaunchUrl(url))
      await launchUrl(url, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final horizontalPadding = isMobile ? 20.0 : 90.0;
    final bool canManage = _userRole == 'MANAJEMEN_WO';

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SizedBox(
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final scaleFactor =
                  isMobile
                      ? 1.0
                      : (constraints.maxWidth / 1200).clamp(0.75, 1.0);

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
                      "Global Vendors",
                      style: TextStyle(
                        fontSize: isMobile ? 28 : 28 * scaleFactor,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                  ),
                  SizedBox(height: isMobile ? 20 : 20 * scaleFactor),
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
                        if (canManage) ...[ //kl manager bs add vendor
                          const SizedBox(width: 16),
                          CustomButton(
                            label: 'Add Vendor',
                            icon: FontAwesomeIcons.plus,
                            onPressed: () async {
                              _openVendorDialog();
                            },
                            scale: scaleFactor,
                            isMobile: isMobile,
                          ),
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
                              child: _buildVendorGrid(
                                scaleFactor,
                                isMobile,
                                canManage,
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
//grid vendor
  Widget _buildVendorGrid(double scale, bool isMobile, bool canManage) {
    if (_filteredVendors.isEmpty) {
      return const Center(child: Text("No vendors found."));
    }

    return GridView.builder(
      padding: const EdgeInsets.only(bottom: 20),
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: isMobile ? 500 : 450 * scale,
        mainAxisExtent: 180 * scale,
        crossAxisSpacing: 15 * scale,
        mainAxisSpacing: 15 * scale,
      ),
      itemCount: _filteredVendors.length,//jmlh item sebanyak yg muncul di filter
      itemBuilder: (context, index) {
        return _buildVendorCard(_filteredVendors[index], scale, canManage);
      },
    );
  }
//template card vendor
  Widget _buildVendorCard(
    Map<String, dynamic> vendor,
    double scale,
    bool canManage,
  ) {
    return GestureDetector(
      onTap: () {
        showDialog(
          context: context,
          builder: (context) => VendorDetailPopup(vendorData: vendor),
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
              color: Color(0x0D000000),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // kiri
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
            // tengah
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          vendor['name'] ?? 'Vendor',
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
                      color: const Color.fromARGB(255, 247, 188, 220),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      (vendor['category'] ?? '-').toString().toUpperCase(),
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
                    vendor['contact_person'],
                    scale,
                  ),
                  SizedBox(height: 4 * scale),
                  _buildInfo(FontAwesomeIcons.envelope, vendor['email'], scale),
                  SizedBox(height: 8 * scale),
                  Text(
                    vendor['notes'] ?? 'No notes.',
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
            // kanan
            Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                 if (canManage)
                        Row(
                          children: [
                            IconButton(
                              padding: EdgeInsets.zero,
                              constraints: BoxConstraints(),
                              icon: const Icon(
                                Icons.edit,
                                color:  Colors.grey,
                              ),
                              tooltip: "Edit Vendor",
                              onPressed: () => _openVendorDialog(vendor: vendor),
                            ),
                           
                            SizedBox(width: 10 * scale),
                            IconButton(
                              padding: EdgeInsets.zero,
                              constraints: BoxConstraints(),
                              icon: const Icon(
                                Icons.delete,
                                color: Color(0xffDE6060),
                              ),
                              tooltip: "Delete Vendor",
                              onPressed: () => _deleteVendor(
                                vendor['id'],
                                vendor['name'] ?? 'Vendor',
                              ),
                            ),
                           
                          ],
                        ),
                Spacer(),
                 GestureDetector(
                  onTap: () => _launchWA(vendor['phone']),
                  child: FaIcon(
                    FontAwesomeIcons.whatsapp,
                    size: 20 * scale,
                    color: const Color(0xFF25D366),
                  ),
                ),
                  
                
                SizedBox(height: 12 * scale),
                GestureDetector(
                  onTap: () => _launchEmail(vendor['email']),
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
//template info vendor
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

// form dialog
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
  late PhoneController phoneController;
  late TextEditingController emailController;
  late TextEditingController addressController;
  late TextEditingController notesController;

  List<String> _categoryOptions = [];
  String? _selectedCategory;
  
  bool isSubmitting = false;
  bool get isEditing => widget.vendor != null;
  bool get _isFormValid =>
      nameController.text.isNotEmpty &&
      _selectedCategory != null &&
      cpController.text.isNotEmpty &&
      phoneController.value.nsn.isNotEmpty;

  @override
  void initState() { 
    super.initState();
    _fetchCategories();
    nameController = TextEditingController(text: widget.vendor?['name']);
    cpController = TextEditingController(
      text: widget.vendor?['contact_person'],
    );
    PhoneNumber initialPhone;
    if (widget.vendor?['phone'] != null &&
        widget.vendor!['phone'].toString().isNotEmpty) {
      try {
        initialPhone = PhoneNumber.parse(widget.vendor!['phone']);
      } catch (e) {
        initialPhone = const PhoneNumber(isoCode: IsoCode.ID, nsn: '');
      }
    } else {
      initialPhone = const PhoneNumber(isoCode: IsoCode.ID, nsn: '');
    }

    phoneController = PhoneController(initialValue: initialPhone);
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
//fetch kategori vendor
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
      final response = await _supabase.from('vendors').select('category'); //ambil data kategori dr supabase
      if (mounted) {
        final Set<String> uniqueCats = {}; //set supaya tdk ada kategori dobel
        uniqueCats.addAll(presetCategories); //masukkan preset
        for (var item in response) {
          if (item['category'] != null)
            uniqueCats.add(item['category'] as String);  //masukkan vendor yg ada di db
        }
        setState(() {
          _categoryOptions = uniqueCats.toList()..sort(); //ganti dr set ke list dan sort
          
        });
      }
    } catch (e) {
      setState(() {
        _categoryOptions = ['VENUE', 'CATERING', 'OTHER']; //fallback kl error pake kategori standar sj
        
      });
    }
  }
//function utk save vendor
  Future<void> _saveVendor() async {
    if (!_isFormValid) return;

    setState(() => isSubmitting = true);
    try {
      final user = _supabase.auth.currentUser; //ambil user skrg
      String managerId = '';
      if (user != null) { //utk ambil manager id, supaya vendor terhubung dgn managernya
        final data =
            await _supabase
                .from('profiles')
                .select('id, role, manager_id')
                .eq('id', user.id)
                .single();
        managerId =
            data['role'] == 'MANAJEMEN_WO' ? data['id'] : data['manager_id'];
      }

      final dataToSave = {
        'name': nameController.text,
        'contact_person': cpController.text,
        'phone': phoneController.value.international,
        'category': _selectedCategory,
        'email': emailController.text,
        'address': addressController.text,
        'notes': notesController.text,
        'created_by': managerId,
        'owner_id': managerId,
      };
//kl user edit vendor nnt update, kl tidak insert data baru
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
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      if (mounted) setState(() => isSubmitting = false);
    }
  }
//ui form dialog
  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final scale =
        isMobile
            ? 1.0
            : (MediaQuery.of(context).size.width / 1200).clamp(0.75, 1.0);

    return Dialog(
      insetPadding:
          isMobile
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      backgroundColor: Colors.transparent,
      child: Container(
        padding: EdgeInsets.all(24 * scale),
        width: isMobile ? double.infinity : 600 * scale,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Text(
                  isEditing ? 'Edit Vendor' : 'Add New Vendor',
                  style: GoogleFonts.montserrat(
                    fontSize: 16 * scale,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              SizedBox(height: 30),
              _labelText('VENDOR NAME', scale),
              SizedBox(height: 5),
              _inputText(nameController, "Vendor Name", scale),
              SizedBox(height: 20),
              _labelText('CATEGORY', scale),
              SizedBox(height: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: const Color(0xffEFE8F3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedCategory,
                    hint: Text(
                      "Select Category",
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 14 * scale,
                      ),
                    ),
                    isExpanded: true,
                    dropdownColor: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    icon: const Icon(
                      Icons.arrow_drop_down,
                      color: Color(0xff917492),
                    ),
                    items:
                        _categoryOptions
                            .map(
                              (e) => DropdownMenuItem(
                                value: e,
                                child: Text(
                                  e,
                                  style: TextStyle(fontSize: 14 * scale),
                                ),
                              ),
                            )
                            .toList(),
                    onChanged: (v) => setState(() => _selectedCategory = v),
                  ),
                ),
              ),
              SizedBox(height: 20),
              _labelText('CONTACT PERSON', scale),
              SizedBox(height: 5),
              _inputText(cpController, "Contact Person", scale),
              SizedBox(height: 20),
              _labelText('VENDOR CONTACTS', scale),
              SizedBox(height: 5),
              Row(
                children: [
                  Expanded(child: _inputText(emailController, "Email", scale)),
                  SizedBox(width: 10),
                  Expanded(
                    child: Theme(
                      data: Theme.of(context).copyWith( //utk menyesuaikan tema phone input 
                        dialogTheme: const DialogTheme(
                          backgroundColor: Colors.white,
                          surfaceTintColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.all(Radius.circular(10)),
                          ),
                        ),
                        inputDecorationTheme: const InputDecorationTheme(
                          filled: true,
                          fillColor: Color(0xffEFE8F3),
                        ),
                      ),
                      child: PhoneFormField(
                        controller: phoneController,
                        onChanged: (_) => setState(() {}),
                        countrySelectorNavigator:
                            const CountrySelectorNavigator.dialog(),
                        isCountryButtonPersistent: true,
                        decoration: InputDecoration(
                          hintText: "81234567890",
                          hintStyle: TextStyle(
                            fontSize: 14 * scale,
                            color: const Color(0xffCBC5CF),
                          ),
                          filled: true,
                          fillColor: const Color(0xffEFE8F3),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide.none,
                          ),
                          errorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: Colors.red),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20),
              _labelText('ADDRESS', scale),
              SizedBox(height: 5),
              _inputText(addressController, "Address", scale),
              SizedBox(height: 20),
              _labelText('NOTES', scale),
              SizedBox(height: 5),
              _inputText(notesController, "Notes", scale),
              SizedBox(height: 30),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xffD5D4DF),
                      elevation: 0,
                      padding: EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 20,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    child: Text(
                      "CANCEL",
                      style: GoogleFonts.montserrat(
                        fontWeight: FontWeight.bold,
                        color: const Color(0xff5E5757),
                        fontSize: 12 * scale,
                      ),
                    ),
                  ),
                  SizedBox(width: 10),
                  ElevatedButton(
                    onPressed:
                        (isSubmitting || !_isFormValid) ? null : _saveVendor,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xffE673B2),
                      disabledBackgroundColor: const Color(
                        0xffE673B2,
                      ).withValues(alpha :0.5),
                      disabledForegroundColor: Colors.white.withValues(alpha :0.7),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 20,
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
                              child: CircularProgressIndicator( //loading
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                            : Text(
                              "SAVE",
                              style: GoogleFonts.montserrat(
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                fontSize: 12 * scale,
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
//template label text
  Widget _labelText(String text, double scale) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Text(
        text,
        style: GoogleFonts.montserrat(
          fontSize: 12 * scale,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

//template input text
  Widget _inputText(TextEditingController c, String h, double s) {
    return TextFormField(
      controller: c,
      decoration: InputDecoration(
        hintText: h,
        hintStyle: TextStyle(color: Colors.grey, fontSize: 14 * s),
        filled: true,
        fillColor: const Color(0xffEFE8F3),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
    );
  }
}
