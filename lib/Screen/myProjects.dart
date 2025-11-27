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

  @override
  void initState() {
    super.initState();
    _initStream();
  }

  Future<void> _initStream() async {
    final managerId = await getActiveManagerId(); // Fungsi dari main.dart
    if (managerId.isEmpty) return;

    setState(() {
      _projectStream = Supabase.instance.client
          .from('projects')
          .stream(primaryKey: ['id'])
          .eq('created_by', managerId) // Filter milik manager
          .order('created_at');
    });
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final isTablet = ResponsiveBreakpoints.of(context).isTablet;
    final horizontalPadding = isMobile ? 20.0 : (isTablet ? 70.0 : 90.0);

    return Scaffold(
      key: _scaffoldKey, // 2. Pasang Key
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

                  // Title
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                    ),
                    child: Text(
                      'My Projects',
                      style: TextStyle(
                        fontSize: 28 * scaleFactor,
                        fontWeight: FontWeight.w500,
                        color: Colors.black,
                      ),
                    ),
                  ),
                  SizedBox(height: isMobile ? 20 : 20 * scaleFactor),

                  // Filter dan Button
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          flex: 1,
                          child: filterButton(scaleFactor, isMobile),
                        ),
                        SizedBox(width: 10),
                        addProject(scaleFactor, isMobile),
                      ],
                    ),
                  ),
                  SizedBox(height: isMobile ? 20 : 20 * scaleFactor),

                  // Grid Projects dengan StreamBuilder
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

                        // Filter logika (Opsional, bisa dikembangkan nanti)
                        final filteredProjects =
                            projects.where((project) {
                              // Normalize status ke lower case
                              final status =
                                  (project['status'] ?? '')
                                      .toString()
                                      .toLowerCase();

                              if (selectedSort == filterOptions.all)
                                return true;

                              if (selectedSort == filterOptions.ongoing &&
                                  status == 'on_going')
                                return true;
                              if (selectedSort == filterOptions.done &&
                                  status == 'completed')
                                return true;
                              if (selectedSort == filterOptions.cancelled &&
                                  status == 'cancelled')
                                return true;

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
                                minCrossAxisExtent: isMobile ? 200 : 280,
                                maxCrossAxisExtent: isMobile ? 350 : 500,
                                mainAxisSpacing: 15,
                                crossAxisSpacing: 15,
                                childAspectRatio:
                                    isMobile ? 1.6 : (isTablet ? 2.0 : 2.3),
                              ),
                              shrinkWrap: true,
                              itemCount: filteredProjects.length,
                              itemBuilder: (context, index) {
                                final project = filteredProjects[index];
                                return GridItem(
                                  project: project,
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
        // Membuka Modal Create Project yang sudah Anda buat
        await showDialog(
          context: context,
          builder: (context) => const CreateProjectModal(),
        );
      },
      scale: scale,
      isMobile: isMobile,
    );
  }
}

class GridItem extends StatelessWidget {
  final Map<String, dynamic> project;
  final Function(Widget, {int? menuIndex})? onNavigate;
  const GridItem({super.key, required this.project, required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    final String projectId = project['id'];
    final String projectName = project['project_name'] ?? 'Untitled Project';
    final String status = project['status'] ?? 'Unknown';

    // Hitung Progress (Misal dari budget atau task - sementara dummy dulu)
    // Nanti bisa diupdate dengan query tambahan jika perlu
    final double progressValue = 0.7; // Contoh 70%

    return LayoutBuilder(
      builder: (context, constraints) {
        final containerWidth = constraints.maxWidth;
        final scaleFactor = (containerWidth / 350).clamp(0.7, 1.0);

        return GestureDetector(
          onTap: () {
            // NAVIGASI KE DETAIL PROYEK
            // Kita kirim ID Proyek ke ProjectNavigator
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
                        'images/project.png', // Ganti icon default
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
                          SizedBox(height: 4 * scaleFactor),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 6 * scaleFactor,
                              vertical: 3 * scaleFactor,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xffEDEDED),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              status,
                              style: GoogleFonts.montserrat(
                                fontSize: 11 * scaleFactor,
                              ),
                              maxLines: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12 * scaleFactor),
                Text(
                  'Progress',
                  style: GoogleFonts.montserrat(
                    fontSize: 12 * scaleFactor,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                ),
                SizedBox(height: 6 * scaleFactor),
                LinearProgressBar(
                  maxSteps: 100,
                  currentStep: (progressValue * 100).toInt(),
                  progressType: LinearProgressBar.progressTypeLinear,
                  progressColor: const Color(0xff917492),
                  backgroundColor: const Color(0xffEDEDED),
                  minHeight: 5 * scaleFactor,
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

// class _GridState extends State<GridItem> {
//   @override
//   Widget build(BuildContext context) {
//     return LayoutBuilder(
//       builder: (context, constraints) {
//         // Hitung scale factor berdasarkan lebar container
//         final containerWidth = constraints.maxWidth;
//         final scaleFactor = (containerWidth / 350).clamp(0.7, 1.0);

//         return Container(
//           decoration: BoxDecoration(
//             color: Colors.white,
//             borderRadius: BorderRadius.circular(10),
//             boxShadow: [
//               BoxShadow(
//                 color: Color(0x10000000),
//                 spreadRadius: 0.3,
//                 blurRadius: 5,
//                 offset: Offset(1, 4),
//               ),
//             ],
//           ),
//           padding: EdgeInsets.all(12 * scaleFactor),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             mainAxisAlignment: MainAxisAlignment.center,
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               Row(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   ClipRRect(
//                     borderRadius: BorderRadius.circular(5),
//                     child: Image.asset(
//                       'images/profile.jpg',
//                       width: 40 * scaleFactor,
//                       height: 40 * scaleFactor,
//                       fit: BoxFit.cover,
//                     ),
//                   ),
//                   SizedBox(width: 10 * scaleFactor),
//                   Expanded(
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       mainAxisSize: MainAxisSize.min,
//                       children: [
//                         Text(
//                           'Project Title',
//                           style: GoogleFonts.montserrat(
//                             fontSize: 14 * scaleFactor,
//                             fontWeight: FontWeight.bold,
//                           ),
//                           maxLines: 1,
//                           overflow: TextOverflow.ellipsis,
//                         ),
//                         SizedBox(height: 4 * scaleFactor),
//                         Container(
//                           padding: EdgeInsets.symmetric(
//                             horizontal: 6 * scaleFactor,
//                             vertical: 3 * scaleFactor,
//                           ),
//                           decoration: BoxDecoration(
//                             color: Color(0xffEDEDED),
//                             borderRadius: BorderRadius.circular(8),
//                           ),
//                           child: Text(
//                             'On-going',
//                             style: GoogleFonts.montserrat(
//                               fontSize: 11 * scaleFactor,
//                             ),
//                             maxLines: 1,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ],
//               ),
//               SizedBox(height: 12 * scaleFactor),
//               Text(
//                 'Progress',
//                 style: GoogleFonts.montserrat(
//                   fontSize: 12 * scaleFactor,
//                   fontWeight: FontWeight.bold,
//                 ),
//                 maxLines: 1,
//               ),
//               SizedBox(height: 6 * scaleFactor),
//               LinearProgressBar(
//                 maxSteps: 10,
//                 currentStep: 7,
//                 progressType: LinearProgressBar.progressTypeLinear,
//                 progressColor: Color(0xff917492),
//                 backgroundColor: Color(0xffEDEDED),
//                 minHeight: 5 * scaleFactor,
//                 borderRadius: BorderRadius.circular(10),
//               ),
//             ],
//           ),
//         );
//       },
//     );
//   }
// }

class CreateProjectModal extends StatefulWidget {
  const CreateProjectModal({super.key});

  @override
  State<CreateProjectModal> createState() => _CreateProjectModalState();
}

class _CreateProjectModalState extends State<CreateProjectModal> {
  final _formKey = GlobalKey<FormState>();

  // Controllers untuk Project
  final _projectNameController = TextEditingController();
  final _venueController = TextEditingController();
  final _dateController = TextEditingController();
  late PhoneController _phoneController;

  // Controllers untuk Client (Sekaligus Akun)
  final _clientNameController = TextEditingController();
  final _clientEmailController = TextEditingController();
  final _clientPhoneController = TextEditingController();
  final _clientPasswordController = TextEditingController(
    text: 'password123',
  ); // Default password

  @override
  void initState() {
    super.initState();
    // Inisialisasi PhoneController dengan default Indonesia (+62)
    _phoneController = PhoneController(
      initialValue: const PhoneNumber(isoCode: IsoCode.ID, nsn: ''),
    );
  }

  @override
  void dispose() {
    // Jangan lupa dispose controller
    _projectNameController.dispose();
    _venueController.dispose();
    _dateController.dispose();
    _clientNameController.dispose();
    _clientEmailController.dispose();
    _phoneController.dispose();
    _clientPasswordController.dispose();
    super.dispose();
  }

  bool _isLoading = false;
  DateTime? _selectedDate;

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2101),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _dateController.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  Future<void> _saveProjectAndClient() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final supabase = Supabase.instance.client;

    try {
      // LANGKAH 1: Buat Akun Client dulu (Panggil RPC yang sudah kita buat)
      // Fungsi ini membuat user di Auth & Profiles, lalu mengembalikan ID-nya
      final newClientId = await supabase.rpc(
        'create_client_account',
        params: {
          'email_input': _clientEmailController.text.trim(),
          'password_input': _clientPasswordController.text.trim(),
          'full_name_input': _clientNameController.text.trim(),
        },
      );

      print("Client Account Created: $newClientId");

      // LANGKAH 2: Buat Project Baru & Sambungkan ke Client tadi
      await supabase.from('projects').insert({
        'project_name': _projectNameController.text.trim(),
        'venue_location': _venueController.text.trim(),
        'event_date': _dateController.text.trim(),
        // Data Client (Text)
        'client_name': _clientNameController.text.trim(),
        'client_email': _clientEmailController.text.trim(),
        'client_phone': _phoneController.value.international,
        // Link ke Akun Client (Foreign Key)
        'linked_client_id': newClientId,
        // Link ke Pembuat (Manager yang sedang login)
        'created_by': supabase.auth.currentUser?.id,
        'status': 'on_going',
      });

      if (mounted) {
        Navigator.pop(context, true); // Return true agar parent me-refresh list
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Project & Client Account Created Successfully!'),
          ),
        );
      }
    } catch (e) {
      print("Error: $e");
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed: ${e.toString()}')));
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
          backgroundColor:
              Colors.transparent, // Transparan agar radius terlihat
          child: Container(
            width: isMobile ? double.infinity : 600 * scaleFactor,
            // Hapus height fix agar menyesuaikan konten, tapi beri batas maksimal
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.9,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius:
                  isMobile ? BorderRadius.zero : BorderRadius.circular(20),
            ),
            child: Column(
              // Ganti jadi Column biasa, jangan SafeArea langsung kalau di Dialog
              mainAxisSize: MainAxisSize.min, // Penting!
              children: [
                // Header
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

                // Scrollable Content
                Flexible(
                  // Gunakan Flexible agar sisanya bisa di-scroll
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(horizontal: 20 * scaleFactor),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // --- FORM SECTION 1: PROJECT ---
                          Text(
                            "PROJECT DETAILS",
                            style: TextStyle(
                              color:
                                  Colors.grey[700], // Ubah warna agar terbaca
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
                          _buildDateFormField(
                            scaleFactor,
                            isMobile,
                            initialDate: null,
                            onChanged: (date) {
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
                          _buildLabel("VENUE LOCATION", scaleFactor, isMobile),
                          _buildTextField(
                            _venueController,
                            "Ex: Gedung Serbaguna...",
                            scaleFactor,
                            isMobile,
                          ),

                          const SizedBox(height: 30),
                          const Divider(),
                          const SizedBox(height: 10),

                          // --- FORM SECTION 2: CLIENT ---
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

                          _buildLabel(
                            "TEMPORARY PASSWORD",
                            scaleFactor,
                            isMobile,
                          ),
                          _buildTextField(
                            _clientPasswordController,
                            "Default: vow12345",
                            scaleFactor,
                            isMobile,
                            isObscure: false,
                          ),

                          _buildLabel("PHONE NUMBER", scaleFactor, isMobile),

                          // Widget PhoneFormField Baru
                          PhoneFormField(
                            controller: _phoneController,
                            validator: PhoneValidator.compose([
                              PhoneValidator.required(context),
                              PhoneValidator.validMobile(context),
                            ]),
                            countrySelectorNavigator:
                                const CountrySelectorNavigator.bottomSheet(),
                            decoration: InputDecoration(
                              hintText:
                                  '812...', // Hint tanpa +62 karena sudah ada flag
                              hintStyle: TextStyle(
                                fontSize: 14 * (isMobile ? 1.0 : scaleFactor),
                                color: const Color(0xffCBC5CF),
                              ),
                              filled: true,
                              fillColor: const Color(
                                0xffEFE8F3,
                              ), // Warna background sama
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
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                            ),
                          ),
                          const SizedBox(
                            height: 20,
                          ), // Jarak bawah agar tidak mepet
                        ],
                      ),
                    ),
                  ),
                ),

                // Footer Buttons (Fixed at bottom)
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment:
                        CrossAxisAlignment.start, // Mengikuti desain target
                    children: [
                      // --- TOMBOL CANCEL ---
                      // Logika: Navigator.pop (Asli)
                      // Desain: ElevatedButton Abu-abu, Radius 5 (Target)
                      ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context); // Logika asli dipertahankan
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(
                            0xffD5D4DF,
                          ), // Warna abu-abu target
                          foregroundColor: const Color(
                            0xff5E5757,
                          ), // Warna teks target
                          elevation:
                              0, // Opsional: biasanya desain flat tidak ada bayangan
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 20,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              5,
                            ), // Radius target
                          ),
                        ),
                        child: const Text(
                          "CANCEL",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            // Ukuran font standar agar aman tanpa variabel 'scale'
                          ),
                        ),
                      ),

                      const SizedBox(
                        width: 10,
                      ), // Jarak mengikuti desain target
                      // --- TOMBOL ACTION (CREATE PROJECT) ---
                      // Logika: _isLoading check & _saveProjectAndClient (Asli)
                      // Desain: Warna Pink, Radius 5 (Target)
                      ElevatedButton(
                        onPressed:
                            _isLoading
                                ? null
                                : _saveProjectAndClient, // Logika asli
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(
                            0xffE673B2,
                          ), // Warna Pink target
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 20,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              5,
                            ), // Radius target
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
                                  "CREATE PROJECT", // Teks asli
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
    final effectiveScale = isMobile ? 1.0 : scaleFactor;
    return Padding(
      padding: EdgeInsets.only(bottom: 5, top: 10),
      child: Text(
        text,
        style: TextStyle(color: Colors.black, fontSize: 12 * effectiveScale),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String hint,
    double scaleFactor,
    bool isMobile, {
    bool isObscure = false,
    IconData? icon,
  }) {
    final effectiveScale = isMobile ? 1.0 : scaleFactor;
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xffEFE8F3),
        borderRadius: BorderRadius.circular(8),
      ),
      child: TextFormField(
        controller: controller,
        obscureText: isObscure,
        validator: (val) => val == null || val.isEmpty ? 'Required' : null,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
            fontSize: 14 * effectiveScale,
            color: Color(0xffCBC5CF),
          ),
          suffixIcon:
              icon != null
                  ? Icon(
                    icon,
                    size: 16 * effectiveScale,
                    color: Colors.grey[700],
                  )
                  : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildDateFormField(
    double scaleFactor,
    bool isMobile, {
    DateTime? initialDate,
    required Function(DateTime?) onChanged,
  }) {
    final effectiveScale = isMobile ? 1.0 : scaleFactor;

    return DateTimeFormField(
      decoration: InputDecoration(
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
        suffixIcon: Icon(
          Icons.calendar_month_rounded,
          color: const Color(0xffE673B2),
          size: 20 * effectiveScale,
        ),
      ),

      mode: DateTimeFieldPickerMode.date,
      initialPickerDateTime:
          initialDate ?? DateTime.now().add(const Duration(days: 30)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      dateFormat: DateFormat('dd MMMM yyyy'),
      onChanged: onChanged,

      validator: (DateTime? dateTime) {
        if (dateTime == null) {
          return 'Please select a date';
        }
        return null;
      },
    );
  }
}
