import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:vow_web/widgets/header.dart';
import 'package:linear_progress_bar/linear_progress_bar.dart';
import 'package:vow_web/widgets/filterDropdown.dart';
import 'package:vow_web/widgets/addButton.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:date_field/date_field.dart';
import 'package:vow_web/widgets/projectNavigator.dart';
import 'package:vow_web/main.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:phone_form_field/phone_form_field.dart';

class Event extends StatefulWidget {
  final Function(Widget, {int? menuIndex})? onNavigate;
  const Event({super.key, this.onNavigate});

  @override
  State<Event> createState() => _EventState();
}

enum filterOptions { all, ongoing, done, cancelled }

class _EventState extends State<Event> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  filterOptions selectedSort = filterOptions.all;
  Stream<List<Map<String, dynamic>>>? _projectStream;

  // State untuk Role Check
  String? _userRole;
  bool _checkingRole = true;

  @override
  void initState() {
    super.initState();
    _checkUserRole();
  }

  Future<void> _checkUserRole() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        final data =
            await Supabase.instance.client
                .from('profiles')
                .select('role')
                .eq('id', user.id)
                .maybeSingle();

        if (mounted) {
          setState(() {
            _userRole = data?['role'];
            _checkingRole = false;
          });

          // Hanya load data jika BUKAN client
          if (_userRole != 'client') {
            _initStream();
          }
        }
      }
    } catch (e) {
      debugPrint("Error checking role: $e");
      if (mounted) setState(() => _checkingRole = false);
    }
  }

  Future<void> _initStream() async {
    final managerId = await getActiveManagerId();
    if (managerId.isEmpty) return;

    setState(() {
      _projectStream = Supabase.instance.client
          .from('projects')
          .stream(primaryKey: ['id'])
          .eq(
            'owner_id',
            managerId,
          ) // Filter agar hanya project milik manager ini yang muncul
          .order('created_at');
    });
  }

  @override
  Widget build(BuildContext context) {
    // 1. Loading Role
    if (_checkingRole) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // 2. Tampilan Terkunci untuk Client
    if (_userRole == 'client') {
      return Scaffold(
        backgroundColor: Colors.white,
        key: _scaffoldKey,
        body: SafeArea(
          child: Column(
            children: [
              Header(scaffoldKey: _scaffoldKey),
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.lock_person_rounded,
                        size: 80,
                        color: Colors.grey[300],
                      ),
                      const SizedBox(height: 20),
                      Text(
                        "Access Restricted",
                        style: GoogleFonts.montserrat(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[700],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        "Clients cannot view the internal project list.",
                        style: GoogleFonts.montserrat(
                          fontSize: 16,
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // 3. Tampilan Project List (Manager/Tim)
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final isTablet = ResponsiveBreakpoints.of(context).isTablet;
    final horizontalPadding = isMobile ? 20.0 : (isTablet ? 70.0 : 90.0);

    // --- LOGIKA PERIZINAN ADD BUTTON ---
    final bool canAddProject = _userRole == 'MANAJEMEN_WO';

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
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Header(scaffoldKey: _scaffoldKey),
                  SizedBox(height: isMobile ? 20 : 20 * scaleFactor),

                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                    ),
                    child: Text(
                      'My Projects',
                      style: TextStyle(
                        fontSize: 28 * scaleFactor,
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
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(child: filterButton(scaleFactor, isMobile)),
                        if (canAddProject) ...[
                          const SizedBox(width: 10),
                          addProject(scaleFactor, isMobile),
                        ],
                      ],
                    ),
                  ),
                  SizedBox(height: isMobile ? 20 : 20 * scaleFactor),

                  Expanded(
                    child: StreamBuilder<List<Map<String, dynamic>>>(
                      stream: _projectStream,
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return Center(
                            child: Text('Error: ${snapshot.error}'),
                          );
                        }
                        if (!snapshot.hasData) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }

                        final projects = snapshot.data!;
                        final filteredProjects =
                            projects.where((project) {
                              final status =
                                  (project['status'] ?? '')
                                      .toString()
                                      .toLowerCase();

                              if (selectedSort == filterOptions.all) {
                                return true;
                              }
                              if (selectedSort == filterOptions.ongoing &&
                                  status == 'on_going') {
                                return true;
                              }
                              if (selectedSort == filterOptions.done &&
                                  status == 'completed') {
                                return true;
                              }
                              if (selectedSort == filterOptions.cancelled &&
                                  status == 'cancelled') {
                                return true;
                              }
                              return false;
                            }).toList();

                        if (filteredProjects.isEmpty) {
                          return const Center(
                            child: Text("No projects found."),
                          );
                        }

                        return SingleChildScrollView(
                          child: Padding(
                            padding: EdgeInsets.only(
                              left: horizontalPadding,
                              right: horizontalPadding,
                              bottom: 20,
                            ),
                            child: ResponsiveGridView.builder(
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate: ResponsiveGridDelegate(
                                // REVISI: Paksa 1 kolom di mobile dengan nilai minimum besar
                                minCrossAxisExtent: isMobile ? 600 : 280,
                                maxCrossAxisExtent: isMobile ? 600 : 500,
                                mainAxisSpacing: 15,
                                crossAxisSpacing: 15,
                                childAspectRatio:
                                    isMobile ? 1.6 : (isTablet ? 2.0 : 2.3),
                              ),
                              shrinkWrap: true,
                              itemCount: filteredProjects.length,
                              itemBuilder: (context, index) {
                                return GridItem(
                                  project: filteredProjects[index],
                                  onNavigate: widget.onNavigate,
                                );
                              },
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  String getFilterText(filterOptions option) {
    switch (option) {
      case filterOptions.all:
        return 'Filter : All Projects';
      case filterOptions.ongoing:
        return 'Filter : On-Going';
      case filterOptions.done:
        return 'Filter : Done';
      case filterOptions.cancelled:
        return 'Filter : Cancelled';
    }
  }

  Widget filterButton(double scale, bool isMobile) {
    return FilterDropdown<filterOptions>(
      selectedValue: selectedSort,
      scale: scale,
      isMobile: isMobile,
      getDisplayText: getFilterText,
      options: const [
        FilterOption(label: 'All Projects', value: filterOptions.all),
        FilterOption(label: 'On Going', value: filterOptions.ongoing),
        FilterOption(label: 'Done', value: filterOptions.done),
        FilterOption(label: 'Cancelled', value: filterOptions.cancelled),
      ],
      onChanged: (value) {
        setState(() {
          selectedSort = value;
        });
      },
    );
  }

  Widget addProject(double scale, bool isMobile) {
    return CustomButton(
      label: 'New Project',
      icon: FontAwesomeIcons.plus,
      onPressed: () async {
        final result = await showDialog<bool>(
          context: context,
          builder: (context) => const CreateProjectModal(),
        );
        if (result == true) {
          _initStream();
        }
      },
      scale: scale,
      isMobile: isMobile,
    );
  }
}

// --- WIDGET GRID ITEM ---
class GridItem extends StatelessWidget {
  final Map<String, dynamic> project;
  final Function(Widget, {int? menuIndex})? onNavigate;
  const GridItem({super.key, required this.project, required this.onNavigate});

  Color _getStatusBgColor(String status) {
    switch (status.toLowerCase()) {
      case 'on_going':
        return const Color(0xffE6F7ED);
      case 'completed':
      case 'done':
        return const Color(0xffE6F7FF);
      case 'cancelled':
        return const Color(0xffFEEBEB);
      default:
        return const Color(0xffEDEDED);
    }
  }

  Color _getStatusTextColor(String status) {
    switch (status.toLowerCase()) {
      case 'on_going':
        return Colors.green;
      case 'completed':
      case 'done':
        return const Color(0xff0095FF);
      case 'cancelled':
        return Colors.red;
      default:
        return const Color(0xff5E5757);
    }
  }

  double _calculateTimeProgress() {
    try {
      if (project['created_at'] == null || project['event_date'] == null) {
        return 0.0;
      }
      final created = DateTime.parse(project['created_at']);
      final event = DateTime.parse(project['event_date']);
      final now = DateTime.now();
      if (now.isAfter(event)) return 1.0;
      if (now.isBefore(created)) return 0.0;
      final totalDuration = event.difference(created).inSeconds;
      final elapsed = now.difference(created).inSeconds;
      if (totalDuration <= 0) return 0.0;
      return (elapsed / totalDuration).clamp(0.0, 1.0);
    } catch (e) {
      return 0.0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final String projectId = project['id'];
    final String projectName = project['project_name'] ?? 'Untitled Project';
    final String rawStatus = project['status'] ?? 'Unknown';
    final String displayStatus = rawStatus.replaceAll('_', ' ').toUpperCase();
    final double progressValue = _calculateTimeProgress();

    return LayoutBuilder(
      builder: (context, constraints) {
        final containerWidth = constraints.maxWidth;
        final scaleFactor = (containerWidth / 350).clamp(0.7, 1.0);

        return GestureDetector(
          onTap: () {
            onNavigate?.call(
              Projectnavigator(
                selectedEvent: projectId,
                onNavigate: onNavigate,
              ),
            );
          },
          child: Container(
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
            padding: EdgeInsets.all(12 * scaleFactor),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: Image.asset(
                        'images/project.png',
                        width: 40 * scaleFactor,
                        height: 40 * scaleFactor,
                        fit: BoxFit.cover,
                      ),
                    ),
                    SizedBox(width: 10 * scaleFactor),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            projectName,
                            style: GoogleFonts.montserrat(
                              fontSize: 14 * scaleFactor,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(height: 6 * scaleFactor),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 8 * scaleFactor,
                              vertical: 4 * scaleFactor,
                            ),
                            decoration: BoxDecoration(
                              color: _getStatusBgColor(rawStatus),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              displayStatus,
                              style: GoogleFonts.montserrat(
                                fontSize: 10 * scaleFactor,
                                fontWeight: FontWeight.bold,
                                color: _getStatusTextColor(rawStatus),
                              ),
                              maxLines: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 15 * scaleFactor),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Timeline Elapsed',
                      style: GoogleFonts.montserrat(
                        fontSize: 11 * scaleFactor,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey,
                      ),
                    ),
                    Text(
                      "${(progressValue * 100).toInt()}%",
                      style: GoogleFonts.montserrat(
                        fontSize: 11 * scaleFactor,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xff917492),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 6 * scaleFactor),
                LinearProgressBar(
                  maxSteps: 100,
                  currentStep: (progressValue * 100).toInt(),
                  progressType: LinearProgressBar.progressTypeLinear,
                  progressColor:
                      progressValue > 0.9
                          ? const Color(0xffDE6060)
                          : const Color(0xff917492),
                  backgroundColor: const Color(0xffEDEDED),
                  minHeight: 6 * scaleFactor,
                  borderRadius: BorderRadius.circular(10),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// --- MODAL CREATE PROJECT ---
class CreateProjectModal extends StatefulWidget {
  const CreateProjectModal({super.key});

  @override
  State<CreateProjectModal> createState() => _CreateProjectModalState();
}

class _CreateProjectModalState extends State<CreateProjectModal> {
  final _formKey = GlobalKey<FormState>();

  final _projectNameController = TextEditingController();
  final _venueController = TextEditingController();
  final _dateController = TextEditingController();
  late PhoneController _phoneController;

  final _clientNameController = TextEditingController();
  final _clientEmailController = TextEditingController();
  final _clientPasswordController = TextEditingController();

  bool _isLoading = false;
  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    _phoneController = PhoneController(
      initialValue: const PhoneNumber(isoCode: IsoCode.ID, nsn: ''),
    );
  }

  // --- LOGIKA VALIDASI: Cek apakah semua field terisi ---
  bool get _isFormValid =>
      _projectNameController.text.isNotEmpty &&
      _venueController.text.isNotEmpty &&
      _selectedDate != null && // Pastikan tanggal dipilih
      _clientNameController.text.isNotEmpty &&
      _clientEmailController.text.isNotEmpty &&
      _clientPasswordController.text.isNotEmpty &&
      _phoneController.value.nsn.isNotEmpty;

  @override
  void dispose() {
    _projectNameController.dispose();
    _venueController.dispose();
    _dateController.dispose();
    _clientNameController.dispose();
    _clientEmailController.dispose();
    _phoneController.dispose();
    _clientPasswordController.dispose();
    super.dispose();
  }

  Future<void> _saveProjectAndClient() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    String managerId = "";
    try {
      managerId = await getActiveManagerId();
      if (managerId.isEmpty) throw "Manager ID not found. Please re-login.";
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error fetching manager ID: $e"),
            backgroundColor: Colors.red,
          ),
        );
        setState(() => _isLoading = false);
      }
      return;
    }

    const String mySupabaseUrl = 'https://hpzufhjbywxnkzcgjpsr.supabase.co';
    const String mySupabaseKey =
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImhwenVmaGpieXd4bmt6Y2dqcHNyIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjMzMDQxOTcsImV4cCI6MjA3ODg4MDE5N30.NmzK3ve9vdYIF8cg9uIXkGKioHUi4rovOnkOJpuNogU';

    try {
      final url = Uri.parse('$mySupabaseUrl/auth/v1/signup');
      final response = await http.post(
        url,
        headers: {'apikey': mySupabaseKey, 'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': _clientEmailController.text.trim(),
          'password': _clientPasswordController.text.trim(),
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
      if (newUserToken == null) {
        throw "Account created but verify email is required. Please disable 'Confirm Email' in Supabase Auth settings.";
      }

      final tempRestClient = PostgrestClient(
        '$mySupabaseUrl/rest/v1',
        headers: {
          'apikey': mySupabaseKey,
          'Authorization': 'Bearer $newUserToken',
        },
      );

      await tempRestClient.from('profiles').upsert({
        'id': newUserId,
        'full_name': _clientNameController.text.trim(),
        'role': 'CLIENT',
        'is_active': true,
        'manager_id': managerId,
      });

      final mainClient = Supabase.instance.client;
      await mainClient.from('projects').insert({
        'project_name': _projectNameController.text.trim(),
        'venue_location': _venueController.text.trim(),
        'event_date':
            _dateController.text.trim().isNotEmpty
                ? _dateController.text.trim()
                : null,
        'client_name': _clientNameController.text.trim(),
        'client_email': _clientEmailController.text.trim(),
        'client_phone': _phoneController.value.international,
        'linked_client_id': newUserId,
        'owner_id': managerId,
        'created_by': mainClient.auth.currentUser?.id,
        'status': 'on_going',
      });

      if (mounted) {
        // Return true agar halaman depan tahu harus refresh
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Success! Project created for ${_clientEmailController.text}',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      debugPrint("Error: $e");
      if (mounted) {
        String message = e.toString();
        if (message.contains("429")) {
          message = "Too many attempts! Please wait 30 seconds.";
        } else if (message.contains("User already registered")) {
          message = "Email is already registered!";
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = ResponsiveBreakpoints.of(context).isMobile;
        final containerWidth = constraints.maxWidth;
        final scaleFactor = (containerWidth / 350).clamp(0.7, 1.0);

        return Dialog(
          insetPadding:
              isMobile
                  ? EdgeInsets.zero
                  : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
          backgroundColor: Colors.transparent,
          child: Container(
            width: isMobile ? double.infinity : 600 * scaleFactor,
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.9,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius:
                  isMobile ? BorderRadius.zero : BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    'Create New Project',
                    style: TextStyle(
                      fontSize: 20 * scaleFactor,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                ),

                Flexible(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(horizontal: 20 * scaleFactor),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "PROJECT DETAILS",
                            style: TextStyle(
                              color: Colors.grey[700],
                              fontWeight: FontWeight.bold,
                              fontSize: 14 * scaleFactor,
                            ),
                          ),
                          const SizedBox(height: 10),
                          _buildLabel("PROJECT NAME", scaleFactor, isMobile),
                          _buildTextField(
                            _projectNameController,
                            "Wedding - Adam & Eve",
                            scaleFactor,
                            isMobile,
                          ),

                          _buildLabel("EVENT DATE", scaleFactor, isMobile),

                          Theme(
                            data: Theme.of(context).copyWith(
                              colorScheme: const ColorScheme.light(
                                primary: Color(0xffE673B2),
                                onPrimary: Colors.white,
                                onSurface: Colors.black,
                                surface: Colors.white,
                              ),
                              textButtonTheme: TextButtonThemeData(
                                style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xffE673B2),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                ),
                              ),
                              dialogTheme: DialogTheme(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                            child: DateTimeFormField(
                              decoration: _inputDecoration(
                                scaleFactor,
                                isMobile,
                                icon: Icons.calendar_month_rounded,
                              ),
                              mode: DateTimeFieldPickerMode.date,
                              initialPickerDateTime: DateTime.now().add(
                                const Duration(days: 30),
                              ),
                              firstDate: DateTime.now(),
                              lastDate: DateTime(2100),
                              dateFormat: DateFormat('dd MMMM yyyy'),
                              onChanged: (DateTime? date) {
                                if (date != null) {
                                  setState(() {
                                    _selectedDate = date;
                                    _dateController.text = DateFormat(
                                      'yyyy-MM-dd',
                                    ).format(date);
                                  });
                                }
                              },
                            ),
                          ),

                          _buildLabel("VENUE LOCATION", scaleFactor, isMobile),
                          _buildTextField(
                            _venueController,
                            "e.g.: Gedung Serbaguna...",
                            scaleFactor,
                            isMobile,
                          ),

                          const SizedBox(height: 30),
                          const Divider(),
                          const SizedBox(height: 10),

                          Text(
                            "CLIENT ACCOUNT & CONTACT",
                            style: TextStyle(
                              color: Colors.grey[700],
                              fontWeight: FontWeight.bold,
                              fontSize: 14 * scaleFactor,
                            ),
                          ),
                          const SizedBox(height: 10),

                          _buildLabel("CLIENT NAME", scaleFactor, isMobile),
                          _buildTextField(
                            _clientNameController,
                            "Full Name",
                            scaleFactor,
                            isMobile,
                          ),

                          _buildLabel(
                            "CLIENT EMAIL (For Login)",
                            scaleFactor,
                            isMobile,
                          ),
                          _buildTextField(
                            _clientEmailController,
                            "email@example.com",
                            scaleFactor,
                            isMobile,
                          ),

                          _buildLabel("PASSWORD", scaleFactor, isMobile),
                          _buildTextField(
                            _clientPasswordController,
                            "******",
                            scaleFactor,
                            isMobile,
                            isObscure: false,
                          ),

                          _buildLabel("PHONE NUMBER", scaleFactor, isMobile),
                          Theme(
                            data: Theme.of(context).copyWith(
                              dialogTheme: const DialogTheme(
                                backgroundColor: Colors.white,
                                surfaceTintColor: Colors.transparent,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.all(
                                    Radius.circular(10),
                                  ),
                                ),
                              ),
                              inputDecorationTheme: const InputDecorationTheme(
                                fillColor: Color(0xffEFE8F3),
                                filled: true,
                              ),
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                color: const Color(0xffEFE8F3),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: PhoneFormField(
                                controller: _phoneController,
                                onChanged: (_) => setState(() {}),
                                countrySelectorNavigator:
                                    const CountrySelectorNavigator.dialog(),
                                isCountryButtonPersistent: true,
                                decoration: InputDecoration(
                                  hintText: "81234567890",
                                  hintStyle: TextStyle(
                                    fontSize:
                                        14 * (isMobile ? 1.0 : scaleFactor),
                                    color: const Color(0xffCBC5CF),
                                  ),
                                  border: InputBorder.none,
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 14,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xffD5D4DF),
                          foregroundColor: const Color(0xff5E5757),
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 20,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                        child: const Text(
                          "CANCEL",
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        // --- REVISI: Tombol mati jika form tidak valid ---
                        onPressed:
                            (_isLoading || !_isFormValid)
                                ? null
                                : _saveProjectAndClient,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xffE673B2),
                          foregroundColor: Colors.white,
                          // Style saat disabled
                          disabledBackgroundColor: const Color(
                            0xffE673B2,
                          ).withValues(alpha: 0.5),
                          disabledForegroundColor: Colors.white.withValues(
                            alpha: 0.7,
                          ),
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
                            _isLoading
                                ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                                : const Text(
                                  "CREATE PROJECT",
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildLabel(String text, double scaleFactor, bool isMobile) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5, top: 10),
      child: Text(
        text,
        style: TextStyle(
          color: Colors.black,
          fontSize: 12 * (isMobile ? 1.0 : scaleFactor),
        ),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String hint,
    double scaleFactor,
    bool isMobile, {
    bool isObscure = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xffEFE8F3),
        borderRadius: BorderRadius.circular(8),
      ),
      child: TextFormField(
        controller: controller,
        obscureText: isObscure,
        // --- REVISI: Trigger setState saat ngetik agar tombol update ---
        onChanged: (_) => setState(() {}),
        validator: (val) => val == null || val.isEmpty ? 'Required' : null,
        decoration: _inputDecoration(scaleFactor, isMobile, hint: hint),
      ),
    );
  }

  InputDecoration _inputDecoration(
    double scaleFactor,
    bool isMobile, {
    String? hint,
    IconData? icon,
  }) {
    final effectiveScale = isMobile ? 1.0 : scaleFactor;
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        fontSize: 14 * effectiveScale,
        color: const Color(0xffCBC5CF),
      ),
      suffixIcon:
          icon != null
              ? Icon(
                icon,
                size: 20 * effectiveScale,
                color: const Color(0xffE673B2),
              )
              : null,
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
      filled: true,
      fillColor: const Color(0xffEFE8F3),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    );
  }
}
