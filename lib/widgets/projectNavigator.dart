import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; // WAJIB IMPORT INI
import 'package:intl/intl.dart';
import 'package:date_field/date_field.dart';
import 'package:phone_form_field/phone_form_field.dart';

// Import halaman-halaman detail
import 'package:vow_web/widgets/header.dart';
import 'package:vow_web/Screen/project detail/overview.dart';
import 'package:vow_web/Screen/project detail/task.dart';
import 'package:vow_web/widgets/budgetNavigator.dart';
import 'package:vow_web/widgets/vendorNavigator.dart';
import 'package:vow_web/Screen/project detail/guidebookpreview.dart';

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

enum menuMore { edit_detail, duplicate, delete }

enum menuStatus { ongoing, done, canceled }

class ProjectState extends State<Projectnavigator> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  //nanti ini di edit statusnya sesuai database.
  menuStatus? selectedStatus = menuStatus.ongoing;
  int project_index = 0;

  final List<Map<String, dynamic>> _navItems = [
    {'title': 'Overview', 'index': 0},
    {'title': 'Task', 'index': 1},
    {'title': 'Budgets', 'index': 2},
    {'title': 'Vendor & Documents', 'index': 3},
    {'title': 'Guidebook', 'index': 4},
  ];

  late TextEditingController projectNameController;
  late TextEditingController clientNameController1;
  late TextEditingController clientNameController2;
  late TextEditingController emailController;
  late PhoneController phoneController;

  @override
  void initState() {
    super.initState();
    projectNameController = TextEditingController();
    clientNameController1 = TextEditingController();
    clientNameController2 = TextEditingController();
    emailController = TextEditingController();
    phoneController = PhoneController(
      initialValue: PhoneNumber(isoCode: IsoCode.ID, nsn: ''),
    );
  }

  @override
  void dispose() {
    projectNameController.dispose();
    clientNameController1.dispose();
    clientNameController2.dispose();
    emailController.dispose();
    phoneController.dispose();
    super.dispose();
  }

  Widget _buildContent(int index) {
    // Pastikan ID tidak null, atau handle jika null
    final String projectId = widget.selectedEvent ?? '';

    switch (index) {
      case 0:
        return Overview(
          projectId: projectId,
        ); // Nanti Overview juga perlu projectId
      case 1:
        return TaskTab(projectId: projectId); // Nanti Task juga perlu projectId
      case 2:
        return Budgetnavigator(projectId: projectId); // Sudah fix
      case 3:
        return Vendornavigator(projectId: projectId);
      case 4:
        return GuidebookPreview(
          projectId: projectId,
          onNavigate: widget.onNavigate,
        );
      default:
        return Container();
    }
  }

  // List screen project detail
  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final isTablet = ResponsiveBreakpoints.of(context).isTablet;
    final horizontalPadding = isMobile ? 20.0 : (isTablet ? 70.0 : 90.0);

    // 1. STREAM BUILDER: Ambil data Project berdasarkan ID
    return StreamBuilder(
      stream: Supabase.instance.client
          .from('projects')
          .stream(primaryKey: ['id'])
          .eq('id', widget.selectedEvent!),
      builder: (context, snapshot) {
        // Loading State
        if (!snapshot.hasData) {
          return const Scaffold(
            backgroundColor: Colors.white,
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // Ambil Data Proyek
        final projectData = snapshot.data!.first;
        final String projectName = projectData['project_name'] ?? 'No Name';
        final String clientName = projectData['client_name'] ?? 'No Client';

        // Format Tanggal & Hitung Mundur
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
                  final availableWidth = constraints.maxWidth;
                  final scaleFactor =
                      isMobile ? 1.0 : (availableWidth / 1200).clamp(0.75, 1.0);

                  return Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Header(scaffoldKey: _scaffoldKey),
                      SizedBox(height: 20),

                      // Header Project Name (DATA ASLI)
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: horizontalPadding,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                projectName, // <-- Menggunakan Nama Proyek Asli
                                style: TextStyle(
                                  fontSize: isMobile ? 20 : 28 * scaleFactor,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.black,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            SizedBox(width: 20),
                            popupMore(scaleFactor, isMobile),
                          ],
                        ),
                      ),
                      SizedBox(height: 10),

                      // Client Info (DATA ASLI)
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
                                "Client : $clientName | Date : $eventDateStr", // <-- Data Asli
                                style: TextStyle(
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
                                  daysLeft, // <-- Hitung Mundur Otomatis
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11 * scaleFactor,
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

                      // Content Area (Menggunakan Fungsi _buildContent)
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: horizontalPadding,
                            vertical: 10,
                          ),
                          child: Center(
                            child: _buildContent(
                              project_index,
                            ), // <-- Panggil fungsi switch case
                          ),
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
          _navItems.map((item) {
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
                  style: TextStyle(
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

  //popup titik tiga
  Widget popupMore(double scale, bool isMobile) {
    final effectiveScale = isMobile ? 1.0 : scale;

    return PopupMenuButton<menuMore>(
      itemBuilder:
          (context) => <PopupMenuEntry<menuMore>>[
            PopupMenuItem<menuMore>(
              value: menuMore.edit_detail,
              child: Text(
                "Edit Project's Detail",
                style: TextStyle(
                  fontSize: 12 * effectiveScale,
                  color: Colors.black,
                ),
              ),
              onTap: () {
                Future.delayed(const Duration(milliseconds: 100), () {
                  showDialog(
                    context: context,
                    barrierDismissible: true,
                    builder: (context) {
                      return popupEditDetail(scale, isMobile);
                    },
                  );
                });
              },
            ),
            PopupMenuItem<menuMore>(
              value: menuMore.edit_detail,
              child: Text(
                "Duplicate Project",
                style: TextStyle(
                  fontSize: 12 * effectiveScale,
                  color: Colors.black,
                ),
              ),
            ),
            PopupMenuItem<menuMore>(
              value: menuMore.delete,
              padding: EdgeInsets.zero,
              child: Ink(
                decoration: BoxDecoration(color: Color(0xffDB6978)),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Text(
                    "Delete Project",
                    style: TextStyle(
                      fontSize: 12 * effectiveScale,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],

      color: Colors.white,
      shadowColor: Colors.grey,
      offset: Offset(0, 40),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: FaIcon(FontAwesomeIcons.ellipsis, size: 24 * effectiveScale),
    );
  }

  //popup edit project detail
  Widget popupEditDetail(double scale, bool isMobile) {
    final effectiveScale = isMobile ? 1.0 : scale;

    return StatefulBuilder(
      builder: (context, dialogState) {
        return Dialog(
          insetPadding:
              isMobile
                  ? EdgeInsets.zero
                  : EdgeInsets.symmetric(horizontal: 40, vertical: 24),
          child: Container(
            padding: EdgeInsets.all(20 * effectiveScale),
            width: isMobile ? double.infinity : 600 * scale,
            height: isMobile ? double.infinity : null,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius:
                  isMobile ? BorderRadius.zero : BorderRadius.circular(20),
            ),
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Text(
                      'Edit Project Details',
                      style: TextStyle(
                        fontSize: 14 * effectiveScale,
                        color: Colors.black,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                  SizedBox(height: 30),

                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'PROJECT NAME',
                            style: TextStyle(
                              fontSize: 14 * effectiveScale,
                              color: Colors.black,
                            ),
                          ),
                          SizedBox(height: 5),
                          TextFormField(
                            controller: projectNameController,
                            decoration: InputDecoration(
                              hintText: 'Adam - Eve Wedding',
                              hintStyle: TextStyle(
                                fontSize: 14 * effectiveScale,
                                color: Color(0xffCBC5CF),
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
                              fillColor: Color(0xffEFE8F3),
                            ),
                            onChanged: (value) {},
                            validator:
                                (value) =>
                                    value!.isEmpty
                                        ? 'Please enter project name'
                                        : null,
                          ),

                          SizedBox(height: 20),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.start,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'CLIENT NAME',
                                      style: TextStyle(
                                        fontSize: 14 * effectiveScale,
                                        color: Colors.black,
                                      ),
                                    ),
                                    SizedBox(height: 5),
                                    TextFormField(
                                      controller: clientNameController1,
                                      decoration: InputDecoration(
                                        hintText: 'Adam',
                                        hintStyle: TextStyle(
                                          fontSize: 14 * effectiveScale,
                                          color: Color(0xffCBC5CF),
                                        ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          borderSide: BorderSide.none,
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          borderSide: BorderSide.none,
                                        ),
                                        filled: true,
                                        fillColor: Color(0xffEFE8F3),
                                      ),
                                      onChanged: (value) {},
                                      validator:
                                          (value) =>
                                              value!.isEmpty
                                                  ? 'Please enter client name'
                                                  : null,
                                    ),
                                  ],
                                ),
                              ),

                              SizedBox(width: 20),
                              Expanded(
                                child: TextFormField(
                                  controller: clientNameController2,
                                  decoration: InputDecoration(
                                    hintText: 'Eve',
                                    hintStyle: TextStyle(
                                      fontSize: 14 * effectiveScale,
                                      color: Color(0xffCBC5CF),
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
                                    fillColor: Color(0xffEFE8F3),
                                  ),
                                  onChanged: (value) {},
                                  validator:
                                      (value) =>
                                          value!.isEmpty
                                              ? 'Please enter client name'
                                              : null,
                                ),
                              ),
                            ],
                          ),

                          SizedBox(height: 20),

                          Text(
                            'EVENT DATE',
                            style: TextStyle(
                              fontSize: 14 * effectiveScale,
                              color: Colors.black,
                            ),
                          ),
                          SizedBox(height: 5),

                          // Date Field
                          DateTimeFormField(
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
                              fillColor: Color(0xffEFE8F3),
                              suffixIcon: Icon(
                                Icons.calendar_month_rounded,
                                color: Color(0xffE673B2),
                                size: 20 * effectiveScale,
                              ),
                            ),
                            mode: DateTimeFieldPickerMode.date,
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(
                              const Duration(days: 365),
                            ),
                            initialPickerDateTime: DateTime.now().add(
                              const Duration(days: 30),
                            ),
                            dateFormat: DateFormat('dd MMMM yyyy'),
                          ),

                          SizedBox(height: 20),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.start,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'CLIENT CONTACTS',
                                      style: TextStyle(
                                        fontSize: 14 * effectiveScale,
                                        color: Colors.black,
                                      ),
                                    ),
                                    SizedBox(height: 5),
                                    TextFormField(
                                      controller: emailController,
                                      decoration: InputDecoration(
                                        hintText: 'example@email.com',
                                        hintStyle: TextStyle(
                                          fontSize: 14 * effectiveScale,
                                          color: Color(0xffCBC5CF),
                                        ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          borderSide: BorderSide.none,
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          borderSide: BorderSide.none,
                                        ),
                                        filled: true,
                                        fillColor: Color(0xffEFE8F3),
                                      ),
                                      onChanged: (value) {},
                                      validator:
                                          (value) =>
                                              value!.isEmpty
                                                  ? 'Please enter client email'
                                                  : null,
                                    ),
                                  ],
                                ),
                              ),

                              SizedBox(width: 20),
                              Expanded(
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Color(0xffEFE8F3),
                                    borderRadius: BorderRadius.circular(8),
                                  ),

                                  child: PhoneFormField(
                                    controller: phoneController,
                                    countrySelectorNavigator:
                                        const CountrySelectorNavigator.dialog(),
                                    onChanged:
                                        (phoneNumber) =>
                                            print('changed into $phoneNumber'),
                                    enabled: true,
                                    style: TextStyle(
                                      fontSize: 14 * effectiveScale,
                                      color: Colors.black,
                                    ),
                                    isCountrySelectionEnabled: true,
                                    isCountryButtonPersistent: true,
                                    decoration: InputDecoration(
                                      contentPadding: EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 14,
                                      ),
                                      border: InputBorder.none,
                                    ),
                                    countryButtonStyle: CountryButtonStyle(
                                      showDialCode: true,
                                      showIsoCode: true,
                                      showFlag: false,
                                      dropdownIconColor: Color(0xffCBC5CF),
                                      textStyle: TextStyle(
                                        fontSize: 14 * effectiveScale,
                                        color: Colors.black,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          SizedBox(height: 20),

                          Row(
                            children: [
                              Flexible(
                                child: RadioListTile<menuStatus>(
                                  value: menuStatus.ongoing,
                                  groupValue: selectedStatus,
                                  activeColor: Color(0xffE673B2),
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(
                                    'On - Going',
                                    style: TextStyle(
                                      fontSize: 14 * effectiveScale,
                                      color: Colors.black,
                                    ),
                                  ),

                                  onChanged: (menuStatus? value) {
                                    dialogState(() {
                                      selectedStatus = value;
                                    });
                                  },
                                ),
                              ),

                              Flexible(
                                child: RadioListTile<menuStatus>(
                                  value: menuStatus.done,
                                  groupValue: selectedStatus,
                                  activeColor: Color(0xffE673B2),
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(
                                    'Done',
                                    style: TextStyle(
                                      fontSize: 14 * effectiveScale,
                                      color: Colors.black,
                                    ),
                                  ),
                                  onChanged: (menuStatus? value) {
                                    dialogState(() {
                                      selectedStatus = value;
                                    });
                                  },
                                ),
                              ),

                              Flexible(
                                child: RadioListTile<menuStatus>(
                                  value: menuStatus.canceled,
                                  groupValue: selectedStatus,
                                  activeColor: Color(0xffE673B2),
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(
                                    'Canceled',
                                    style: TextStyle(
                                      fontSize: 14 * effectiveScale,
                                      color: Colors.black,
                                    ),
                                  ),
                                  onChanged: (menuStatus? value) {
                                    dialogState(() {
                                      selectedStatus = value;
                                    });
                                  },
                                ),
                              ),
                            ],
                          ),

                          SizedBox(height: 30),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ElevatedButton(
                                onPressed: () {
                                  Navigator.pop(context);
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Color(0xffD5D4DF),
                                  padding:
                                      isMobile
                                          ? EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 12,
                                          )
                                          : EdgeInsets.symmetric(
                                            vertical: 20 * effectiveScale,
                                            horizontal: 16 * effectiveScale,
                                          ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                ),
                                child: Text(
                                  'CANCEL',
                                  style: TextStyle(
                                    fontSize:
                                        isMobile ? 12 : 12 * effectiveScale,
                                    color: Color(0xff5E5757),
                                  ),
                                ),
                              ),

                              SizedBox(width: 10),
                              ElevatedButton(
                                onPressed: () {
                                  //nanti tambahin state dan action untuk update ke database
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Color(0xffE673B2),
                                  padding:
                                      isMobile
                                          ? EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 12,
                                          )
                                          : EdgeInsets.symmetric(
                                            vertical: 20 * effectiveScale,
                                            horizontal: 16 * effectiveScale,
                                          ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                ),
                                child: Text(
                                  'SAVE CHANGES',
                                  style: TextStyle(
                                    fontSize:
                                        isMobile ? 12 : 12 * effectiveScale,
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
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  PopupMenuItem<menuStatus> status(String title, menuStatus option) {
    return PopupMenuItem<menuStatus>(
      enabled: false,
      padding: EdgeInsets.zero,
      child: CheckboxListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 10),
        title: Text(title, style: TextStyle(color: Colors.black, fontSize: 14)),
        value: selectedStatus == option,
        onChanged: (isChecked) {
          setState(() {
            selectedStatus = option;
          });
          Navigator.pop(context);
        },
      ),
    );
  }
}
