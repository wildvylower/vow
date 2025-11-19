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

class Event extends StatefulWidget {
  const Event({super.key});

  @override
  State<Event> createState() => _EventState();
}

enum filterOptions { all, ongoing, done, cancelled }

class _EventState extends State<Event> {
  filterOptions selectedSort = filterOptions.all;

  final _projectStream = Supabase.instance.client
      .from('projects')
      .stream(primaryKey: ['id'])
      .order('created_at');

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final isTablet = ResponsiveBreakpoints.of(context).isTablet;
    final horizontalPadding = isMobile ? 20.0 : (isTablet ? 70.0 : 90.0);

    return Scaffold(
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
                  Header(),
                  SizedBox(height: isMobile ? 20 : 20 * scaleFactor),

                  // Title
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                    ),
                    child: Text(
                      'My Projects',
                      style: GoogleFonts.montserrat(
                        fontSize: isMobile ? 28 : 28 * scaleFactor,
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
                              if (selectedSort == filterOptions.all)
                                return true;
                              String status =
                                  (project['status'] ?? '').toLowerCase();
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
                                return GridItem(project: project);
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

  const GridItem({super.key, required this.project});

  @override
  Widget build(BuildContext context) {
    // Ambil data dari map project
    final String projectName = project['project_name'] ?? 'Untitled Project';
    final String status = project['status'] ?? 'Unknown';
    final String projectId = project['id'];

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
            Navigator.push(
              context,
              MaterialPageRoute(
                builder:
                    (context) => Projectnavigator(selectedEvent: projectId),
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

  // Controllers untuk Client (Sekaligus Akun)
  final _clientNameController = TextEditingController();
  final _clientEmailController = TextEditingController();
  final _clientPhoneController = TextEditingController();
  final _clientPasswordController = TextEditingController(
    text: 'vow12345',
  ); // Default password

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
        'client_phone': _clientPhoneController.text.trim(),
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
                  : EdgeInsets.symmetric(horizontal: 40, vertical: 24),
          child: Container(
            padding: EdgeInsets.all(20 * scaleFactor),
            width: isMobile ? double.infinity : 600 * scaleFactor,
            height: isMobile ? double.infinity : null,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius:
                  isMobile ? BorderRadius.zero : BorderRadius.circular(20),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  Text(
                    'Create New Project',
                    style: TextStyle(
                      fontSize: 20 * scaleFactor,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  SingleChildScrollView(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "PROJECT DETAILS",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 20),
                          _buildLabel("PROJECT NAME", scaleFactor, isMobile),
                          _buildTextField(
                            _projectNameController,
                            "Ex: Adam & Eve Wedding",
                            scaleFactor,
                            isMobile,
                          ),
                          SizedBox(height: 20),
                          _buildLabel("EVENT DATE", scaleFactor, isMobile),
                          _buildDateFormField(
                            scaleFactor,
                            isMobile,
                            initialDate: null,
                            onChanged: (date) {
                              setState(() {});
                            },
                          ),
                          SizedBox(height: 20),
                          _buildLabel("VENUE LOCATION", scaleFactor, isMobile),
                          _buildTextField(
                            _venueController,
                            "Ex: Gedung Serbaguna...",
                            scaleFactor,
                            isMobile,
                          ),
                          SizedBox(height: 30),
                          Text(
                            "CLIENT ACCOUNT & CONTACT",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 20),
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
                          ), // Biar manager liat

                          _buildLabel("PHONE NUMBER", scaleFactor, isMobile),
                          _buildTextField(
                            _clientPhoneController,
                            "+62...",
                            scaleFactor,
                            isMobile,
                          ),

                          SizedBox(height: 30),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text(
                                  "CANCEL",
                                  style: TextStyle(color: Colors.white),
                                ),
                              ),
                              const SizedBox(width: 16),
                              ElevatedButton(
                                onPressed:
                                    _isLoading ? null : _saveProjectAndClient,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFD9D9D9),
                                  foregroundColor: Colors.black,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 32,
                                    vertical: 20,
                                  ),
                                ),
                                child:
                                    _isLoading
                                        ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                        : const Text("CREATE PROJECT"),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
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
