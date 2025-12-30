import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:date_field/date_field.dart';
import 'package:phone_form_field/phone_form_field.dart';
import 'package:google_fonts/google_fonts.dart';

// Import halaman-halaman detail
import 'package:vow_web/widgets/header.dart';
import 'package:vow_web/Screen/project detail/overview.dart';
import 'package:vow_web/Screen/project detail/task.dart';
import 'package:vow_web/widgets/budgetNavigator.dart';
import 'package:vow_web/widgets/vendorNavigator.dart';
import 'package:vow_web/Screen/project detail/guidebookpreview.dart';

// Import Screen MyProjects untuk navigasi balik
import 'package:vow_web/Screen/myProjects.dart';

class Projectnavigator extends StatefulWidget {
  final String? selectedEvent;
  final Function(Widget, {int? menuIndex})? onNavigate;

  const Projectnavigator({
    super.key,
    required this.selectedEvent,
    required this.onNavigate,
  });

  @override
  State<Projectnavigator> createState() => ProjectState();
}

enum menuMore { edit_detail, delete }

class ProjectState extends State<Projectnavigator> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final supabase = Supabase.instance.client;
  int project_index = 0;
  String? _userRole;

  final List<Map<String, dynamic>> _navItems = [
    {'title': 'Overview', 'index': 0},
    {'title': 'Task', 'index': 1},
    {'title': 'Budgets', 'index': 2},
    {'title': 'Vendor & Documents', 'index': 3},
    {'title': 'Guidebook', 'index': 4},
  ];

  List<Map<String, dynamic>> get _visibleNavItems {
    if (_userRole == 'MANAJEMEN_WO') {
      return _navItems;
    } else {
      return _navItems.where((item) {
        return item['index'] != 2 && item['index'] != 4;
      }).toList();
    }
  }

  @override
  void initState() {
    super.initState();
    _fetchUserRole();
  }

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
          _userRole = data['role'];
        });
      }
    }
  }

  Widget _buildContent(int index) {
    final String projectId = widget.selectedEvent ?? '';
    switch (index) {
      case 0:
        return Overview(projectId: projectId);
      case 1:
        return TaskTab(projectId: projectId);
      case 2:
        if (_userRole != 'MANAJEMEN_WO') return Container();
        return Budgetnavigator(projectId: projectId);
      case 3:
        return Vendornavigator(projectId: projectId);
      case 4:
        if (_userRole != 'MANAJEMEN_WO') return Container();
        return GuidebookPreview(
          projectId: projectId,
          onNavigate: widget.onNavigate,
        );
      default:
        return Container();
    }
  }

  Future<void> _deleteProject() async {
    try {
      await supabase.from('projects').delete().eq('id', widget.selectedEvent!);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Project deleted successfully!")),
        );

        if (widget.onNavigate != null) {
          widget.onNavigate!(
            Event(onNavigate: widget.onNavigate),
            menuIndex: 1,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error deleting project: $e")));
      }
    }
  }

  Future<void> _updateProject(Map<String, dynamic> updatedData) async {
    try {
      await supabase
          .from('projects')
          .update(updatedData)
          .eq('id', widget.selectedEvent!);

      // Refresh UI Manual untuk memastikan header update
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Project details updated!")),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error updating project: $e")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final isTablet = ResponsiveBreakpoints.of(context).isTablet;
    final horizontalPadding = isMobile ? 20.0 : (isTablet ? 70.0 : 90.0);

    return StreamBuilder(
      stream: supabase
          .from('projects')
          .stream(primaryKey: ['id'])
          .eq('id', widget.selectedEvent!),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            backgroundColor: Colors.white,
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.data!.isEmpty) {
          return const Scaffold(backgroundColor: Colors.white);
        }

        final projectData = snapshot.data!.first;
        final String projectName = projectData['project_name'] ?? 'No Name';

        String clientInfoText = projectData['client_name'] ?? 'No Client';
        if (projectData['groom_name'] != null &&
            projectData['bride_name'] != null) {
          clientInfoText =
              "${projectData['groom_name']} & ${projectData['bride_name']}";
        }

        String eventDateStr = '-';
        String daysLeft = '-';

        if (projectData['event_date'] != null) {
          final DateTime eventDate = DateTime.parse(projectData['event_date']);
          eventDateStr = DateFormat('dd MMMM yyyy').format(eventDate);

          final int diff = eventDate.difference(DateTime.now()).inDays;
          if (diff > 0)
            daysLeft = '$diff Days Left';
          else if (diff == 0)
            daysLeft = 'Today';
          else
            daysLeft = 'Done';
        }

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
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Header(scaffoldKey: _scaffoldKey),
                      SizedBox(height: 20),

                      // Header Project Name
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: horizontalPadding,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                projectName,
                                style: GoogleFonts.montserrat(
                                  fontSize: isMobile ? 20 : 28 * scaleFactor,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.black,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            SizedBox(width: 20),

                            if (_userRole == 'MANAJEMEN_WO')
                              _buildPopupMenu(
                                scaleFactor,
                                isMobile,
                                projectData,
                              ),
                          ],
                        ),
                      ),
                      SizedBox(height: 10),

                      // Client Info
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: horizontalPadding,
                        ),
                        child: ResponsiveRowColumn(
                          layout:
                              isMobile
                                  ? ResponsiveRowColumnType.COLUMN
                                  : ResponsiveRowColumnType.ROW,
                          rowMainAxisAlignment: MainAxisAlignment.start,
                          rowCrossAxisAlignment: CrossAxisAlignment.start,
                          columnCrossAxisAlignment: CrossAxisAlignment.start,
                          columnSpacing: 10,
                          rowSpacing: 10,
                          children: [
                            ResponsiveRowColumnItem(
                              rowFlex: 3,
                              child: Text(
                                "Client : $clientInfoText | Date : $eventDateStr",
                                style: GoogleFonts.montserrat(
                                  fontSize: isMobile ? 14 : 14 * scaleFactor,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.black,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            ResponsiveRowColumnItem(
                              rowFlex: 1,
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 6 * scaleFactor,
                                  vertical: 3 * scaleFactor,
                                ),
                                decoration: BoxDecoration(
                                  color: Color(0xffE673B2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  daysLeft,
                                  style: GoogleFonts.montserrat(
                                    color: Colors.white,
                                    fontSize: 11 * scaleFactor,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  maxLines: 1,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 20),

                      // Navbar
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: horizontalPadding,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: _buildNavbarRow(scaleFactor, isMobile),
                            ),
                            Divider(
                              thickness: 3,
                              height: 0,
                              color: Color(0xffF799BB),
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: 20),

                      // Content
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: horizontalPadding,
                            vertical: 10,
                          ),
                          child: Center(child: _buildContent(project_index)),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildNavbarRow(double scaleFactor, bool isMobile) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children:
          _visibleNavItems.map((item) {
            bool isActive = project_index == item['index'];
            return GestureDetector(
              onTap: () {
                setState(() {
                  project_index = item['index'];
                });
              },
              child: Container(
                width: 210 * scaleFactor,
                padding: EdgeInsets.symmetric(
                  horizontal: isMobile ? 12 : 20 * scaleFactor,
                  vertical: 8 * scaleFactor,
                ),
                decoration: BoxDecoration(
                  color: isActive ? Color(0xffF799BB) : Colors.transparent,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(6)),
                ),
                child: Text(
                  item['title'],
                  style: GoogleFonts.montserrat(
                    fontSize: isMobile ? 12 : 14 * scaleFactor,
                    fontWeight: FontWeight.w500,
                    color: isActive ? Colors.white : Colors.black,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }).toList(),
    );
  }

  // --- REVISI: POPUP MENU KONSISTEN & RAPI ---
  Widget _buildPopupMenu(
    double scale,
    bool isMobile,
    Map<String, dynamic> projectData,
  ) {
    final effectiveScale = isMobile ? 1.0 : scale;

    return PopupMenuButton<menuMore>(
      // Style agar mirip documents.dart (background putih, no padding default)
      padding: EdgeInsets.zero,
      surfaceTintColor: Colors.white,
      color: Colors.white,
      shadowColor: Colors.grey,
      offset: const Offset(0, 40),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      icon: FaIcon(
        FontAwesomeIcons.ellipsis,
        size: 24 * effectiveScale,
        color: Colors.black,
      ),
      itemBuilder:
          (context) => <PopupMenuEntry<menuMore>>[
            // 1. Edit Detail (Pakai Icon + Row)
            PopupMenuItem<menuMore>(
              value: menuMore.edit_detail,
              child: Row(
                children: [
                  Icon(
                    Icons.edit,
                    size: 16 * effectiveScale,
                    color: Colors.black,
                  ),
                  SizedBox(width: 10 * effectiveScale),
                  Text(
                    "Edit Project Details",
                    style: GoogleFonts.montserrat(
                      fontSize: 12 * effectiveScale,
                      color: Colors.black,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              onTap: () {
                Future.delayed(const Duration(milliseconds: 100), () async {
                  await showDialog(
                    context: context,
                    barrierDismissible: true,
                    builder: (context) {
                      return EditProjectDialog(
                        scale: scale,
                        isMobile: isMobile,
                        projectData: projectData,
                        onSave: _updateProject,
                      );
                    },
                  );
                  // Refresh setelah dialog tutup
                  setState(() {});
                });
              },
            ),

            // 2. Delete Project (Background Merah Full + Icon)
            PopupMenuItem<menuMore>(
              value: menuMore.delete,
              padding: EdgeInsets.zero,
              // Matikan enabled di level item agar container bisa handle tap area penuh
              // (Atau gunakan logic default tapi isi container full)
              child: ClipRRect(
                // BorderRadius bawah mengikuti shape menu
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(10),
                ),
                child: Container(
                  color: const Color(0xffDB6978), // Merah
                  width: double.infinity,
                  height: kMinInteractiveDimension, // Tinggi standar menu item
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete,
                        size: 16 * effectiveScale,
                        color: Colors.white,
                      ),
                      SizedBox(width: 10 * effectiveScale),
                      Text(
                        "Delete Project",
                        style: GoogleFonts.montserrat(
                          fontSize: 12 * effectiveScale,
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              onTap: () {
                Future.delayed(const Duration(milliseconds: 100), () {
                  showDialog(
                    context: context,
                    builder:
                        (ctx) => DeleteProjectDialog(
                          scale: scale,
                          isMobile: isMobile,
                          projectName: projectData['project_name'] ?? 'Project',
                          onConfirm: _deleteProject,
                        ),
                  );
                });
              },
            ),
          ],
    );
  }
}

// --- DIALOGS ---

class EditProjectDialog extends StatefulWidget {
  final double scale;
  final bool isMobile;
  final Map<String, dynamic> projectData;
  final Function(Map<String, dynamic>) onSave;

  const EditProjectDialog({
    super.key,
    required this.scale,
    required this.isMobile,
    required this.projectData,
    required this.onSave,
  });

  @override
  State<EditProjectDialog> createState() => _EditProjectDialogState();
}

class _EditProjectDialogState extends State<EditProjectDialog> {
  late TextEditingController _projectNameCtrl;
  late TextEditingController _groomNameCtrl;
  late TextEditingController _brideNameCtrl;
  late TextEditingController _emailCtrl;
  late PhoneController _phoneCtrl;

  DateTime? _eventDate;
  String _selectedStatus = 'on_going';

  @override
  void initState() {
    super.initState();
    final data = widget.projectData;

    _projectNameCtrl = TextEditingController(text: data['project_name']);
    _groomNameCtrl = TextEditingController(text: data['groom_name'] ?? '');
    _brideNameCtrl = TextEditingController(text: data['bride_name'] ?? '');
    _emailCtrl = TextEditingController(text: data['client_email'] ?? '');

    _phoneCtrl = PhoneController(
      initialValue: PhoneNumber(
        isoCode: IsoCode.ID,
        nsn: data['client_phone'] ?? '',
      ),
    );

    if (data['event_date'] != null) {
      _eventDate = DateTime.parse(data['event_date']);
    }
    _selectedStatus = data['status'] ?? 'on_going';
  }

  @override
  void dispose() {
    _projectNameCtrl.dispose();
    _groomNameCtrl.dispose();
    _brideNameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final effectiveScale = widget.isMobile ? 1.0 : widget.scale;

    return Dialog(
      insetPadding:
          widget.isMobile
              ? EdgeInsets.zero
              : EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      backgroundColor: Colors.transparent,
      child: Container(
        padding: EdgeInsets.all(24 * effectiveScale),
        width: widget.isMobile ? double.infinity : 600 * widget.scale,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Text(
                  'Edit Project Details',
                  style: GoogleFonts.montserrat(
                    fontSize: 16 * effectiveScale,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              SizedBox(height: 30),

              _buildLabel('PROJECT NAME', effectiveScale),
              _buildInput(_projectNameCtrl, 'Project Name', effectiveScale),
              SizedBox(height: 20),

              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel('GROOM NAME', effectiveScale),
                        _buildInput(_groomNameCtrl, 'Groom', effectiveScale),
                      ],
                    ),
                  ),
                  SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel('BRIDE NAME', effectiveScale),
                        _buildInput(_brideNameCtrl, 'Bride', effectiveScale),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20),

              _buildLabel('EVENT DATE', effectiveScale),
              DateTimeFormField(
                initialValue: _eventDate,
                decoration: _inputDecoration(
                  effectiveScale,
                  icon: Icons.calendar_month_rounded,
                ),
                mode: DateTimeFieldPickerMode.date,
                onChanged: (dt) => _eventDate = dt,
                dateFormat: DateFormat('dd MMMM yyyy'),
              ),
              SizedBox(height: 20),

              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel('CLIENT EMAIL', effectiveScale),
                        _buildInput(_emailCtrl, 'Email', effectiveScale),
                      ],
                    ),
                  ),
                  SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel('CLIENT PHONE', effectiveScale),
                        // REVISI: Field Phone seragam dengan lainnya
                        Container(
                          decoration: BoxDecoration(
                            color: const Color(0xffEFE8F3), // Warna seragam
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: PhoneFormField(
                            controller: _phoneCtrl,
                            countrySelectorNavigator:
                                const CountrySelectorNavigator.dialog(),
                            isCountryButtonPersistent: true,
                            decoration: InputDecoration(
                              border: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              errorBorder: InputBorder.none,
                              disabledBorder: InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 14,
                              ),
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20),

              Row(
                children: [
                  Expanded(
                    child: _buildStatusRadio(
                      'On-Going',
                      'on_going',
                      effectiveScale,
                    ),
                  ),
                  Expanded(
                    child: _buildStatusRadio(
                      'Done',
                      'completed',
                      effectiveScale,
                    ),
                  ),
                  Expanded(
                    child: _buildStatusRadio(
                      'Canceled',
                      'cancelled',
                      effectiveScale,
                    ),
                  ),
                ],
              ),

              SizedBox(height: 30),

              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xffD5D4DF),
                      padding: EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 20,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      'CANCEL',
                      style: GoogleFonts.montserrat(
                        color: Color(0xff5E5757),
                        fontWeight: FontWeight.bold,
                        fontSize: 12 * effectiveScale,
                      ),
                    ),
                  ),
                  SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: () {
                      final updatedData = {
                        'project_name': _projectNameCtrl.text,
                        'groom_name': _groomNameCtrl.text,
                        'bride_name': _brideNameCtrl.text,
                        'client_name':
                            "${_groomNameCtrl.text} & ${_brideNameCtrl.text}",
                        'client_email': _emailCtrl.text,
                        'client_phone': _phoneCtrl.value?.nsn ?? '',
                        'event_date': _eventDate?.toIso8601String(),
                        'status': _selectedStatus,
                      };
                      widget.onSave(updatedData);
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xffE673B2),
                      padding: EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 20,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      'SAVE CHANGES',
                      style: GoogleFonts.montserrat(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12 * effectiveScale,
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

  Widget _buildStatusRadio(String label, String val, double scale) {
    return RadioListTile<String>(
      value: val,
      groupValue: _selectedStatus,
      activeColor: Color(0xffE673B2),
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Text(
        label,
        style: GoogleFonts.montserrat(
          fontSize: 12 * scale,
          color: Colors.black,
        ),
      ),
      onChanged: (v) => setState(() => _selectedStatus = v!),
    );
  }

  Widget _buildLabel(String text, double scale) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Text(
      text,
      style: GoogleFonts.montserrat(
        fontSize: 12 * scale,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  Widget _buildInput(TextEditingController c, String h, double s) =>
      TextFormField(controller: c, decoration: _inputDecoration(s, hint: h));

  InputDecoration _inputDecoration(
    double scale, {
    String? hint,
    IconData? icon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.montserrat(
        fontSize: 14 * scale,
        color: const Color(0xffCBC5CF),
      ),
      filled: true,
      fillColor: const Color(0xffEFE8F3),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide.none,
      ),
      suffixIcon:
          icon != null
              ? Icon(icon, size: 20 * scale, color: Color(0xffE673B2))
              : null,
    );
  }
}

class DeleteProjectDialog extends StatelessWidget {
  final double scale;
  final bool isMobile;
  final String projectName;
  final VoidCallback onConfirm;

  const DeleteProjectDialog({
    super.key,
    required this.scale,
    required this.isMobile,
    required this.projectName,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveScale = isMobile ? 1.0 : scale;
    return Dialog(
      insetPadding:
          isMobile
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      backgroundColor: Colors.transparent,
      child: Container(
        padding: EdgeInsets.all(24 * effectiveScale),
        width: isMobile ? double.infinity : 400 * scale,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Text(
                "Delete Project?",
                style: GoogleFonts.montserrat(
                  fontWeight: FontWeight.w600,
                  fontSize: 16 * effectiveScale,
                ),
              ),
            ),
            SizedBox(height: 30),
            RichText(
              text: TextSpan(
                style: GoogleFonts.montserrat(
                  fontSize: 14 * effectiveScale,
                  color: Colors.black87,
                ),
                children: [
                  const TextSpan(
                    text: "Are you sure you want to delete project ",
                  ),
                  TextSpan(
                    text: projectName,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const TextSpan(text: "? This action cannot be undone."),
                ],
              ),
            ),
            SizedBox(height: 30),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xffD5D4DF),
                    foregroundColor: const Color(0xff5E5757),
                    elevation: 0,
                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  child: Text(
                    "CANCEL",
                    style: GoogleFonts.montserrat(
                      fontWeight: FontWeight.bold,
                      fontSize: 12 * effectiveScale,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    onConfirm();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xffDE6060),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  child: Text(
                    "DELETE",
                    style: GoogleFonts.montserrat(
                      fontWeight: FontWeight.bold,
                      fontSize: 12 * effectiveScale,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
