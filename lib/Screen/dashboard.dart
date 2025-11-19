import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vow_web/widgets/header.dart';
import 'package:super_bullet_list/bullet_list.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:vow_web/widgets/projectNavigator.dart';
import 'package:gap/gap.dart';

class Dashboard extends StatefulWidget {
  final Function(Widget, {int? menuIndex})? onNavigate;
  final String userRole; // UPDATE: Terima parameter User Role

  const Dashboard({
    super.key,
    this.onNavigate,
    this.userRole = 'MANAJEMEN_WO', // Default value
  });

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  String? dropdownValue;
  List<Map<String, dynamic>> projectList = []; // Data project asli

  @override
  void initState() {
    super.initState();
    _fetchProjects(); // Ambil data project saat init
  }

  // Fungsi mengambil data project sesuai Role
  Future<void> _fetchProjects() async {
    final supabase = Supabase.instance.client;
    try {
      // RLS Database akan otomatis memfilter:
      // Manager -> Lihat semua
      // Client -> Lihat punya sendiri
      final data = await supabase
          .from('projects')
          .select('id, project_name')
          .order('created_at');

      if (mounted) {
        setState(() {
          projectList = List<Map<String, dynamic>>.from(data);
          // Auto-select project pertama jika ada
          if (projectList.isNotEmpty && dropdownValue == null) {
            dropdownValue = projectList[0]['id'];
          }
        });
      }
    } catch (e) {
      print("Error fetching projects: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final isTablet = ResponsiveBreakpoints.of(context).isTablet;
    final horizontalPadding = isMobile ? 20.0 : (isTablet ? 70.0 : 90.0);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Header(),
            const SizedBox(height: 20),

            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final availableWidth = constraints.maxWidth;
                    final scaleFactor =
                        isMobile
                            ? 1.0
                            : (availableWidth / 1200).clamp(0.75, 1.0);
                    final mobileContainerWidth =
                        isMobile ? constraints.maxWidth : null;

                    return SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Header Dashboard & Dropdown Project
                          ResponsiveRowColumn(
                            layout:
                                isMobile
                                    ? ResponsiveRowColumnType.COLUMN
                                    : ResponsiveRowColumnType.ROW,
                            rowMainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            columnSpacing: 20,
                            rowSpacing: 10,
                            children: [
                              ResponsiveRowColumnItem(
                                rowFlex: 1,
                                child: Container(
                                  width: double.infinity,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "Dashboard",
                                        style: TextStyle(
                                          fontSize: 28 * scaleFactor,
                                          fontWeight: FontWeight.w500,
                                          color: Colors.black,
                                        ),
                                      ),
                                      SizedBox(height: 10 * scaleFactor),
                                      Text(
                                        "Welcome back, ${widget.userRole == 'client' ? 'Client' : 'Manager'}!",
                                        style: TextStyle(
                                          fontSize: 16 * scaleFactor,
                                          fontWeight: FontWeight.w500,
                                          color: Colors.black,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              ResponsiveRowColumnItem(
                                child: Container(
                                  width: isMobile ? mobileContainerWidth : 250,
                                  height: 45 * scaleFactor,
                                  child: InputDecorator(
                                    decoration: InputDecoration(
                                      contentPadding: EdgeInsets.symmetric(
                                        horizontal: 10 * scaleFactor,
                                        vertical: 5 * scaleFactor,
                                      ),
                                      labelText: 'Select Event',
                                      labelStyle: TextStyle(
                                        fontSize: 16 * scaleFactor,
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(5),
                                        borderSide: const BorderSide(
                                          color: Colors.grey,
                                        ),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(5),
                                        borderSide: const BorderSide(
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ),
                                    child: DropdownButtonHideUnderline(
                                      child: DropdownButton<String>(
                                        value: dropdownValue,
                                        isExpanded: true,
                                        hint: const Text("Loading..."),
                                        icon: FaIcon(
                                          FontAwesomeIcons.chevronDown,
                                          size: 14 * scaleFactor,
                                          color: Colors.grey,
                                        ),
                                        style: TextStyle(
                                          fontSize: 13 * scaleFactor,
                                          color: Colors.black,
                                        ),
                                        elevation: 2,
                                        dropdownColor: Colors.white,
                                        // ITEM DROPDOWN DARI DATABASE
                                        items:
                                            projectList.map<
                                              DropdownMenuItem<String>
                                            >((project) {
                                              return DropdownMenuItem<String>(
                                                value: project['id'],
                                                child: Text(
                                                  project['project_name'] ??
                                                      'Untitled',
                                                ),
                                              );
                                            }).toList(),
                                        onChanged: (value) {
                                          setState(() {
                                            dropdownValue = value;
                                          });
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 20 * scaleFactor),

                          // Main Content Area
                          ResponsiveRowColumn(
                            layout:
                                isMobile
                                    ? ResponsiveRowColumnType.COLUMN
                                    : ResponsiveRowColumnType.ROW,
                            rowMainAxisAlignment: MainAxisAlignment.start,
                            rowCrossAxisAlignment: CrossAxisAlignment.start,
                            columnSpacing: 10,
                            rowSpacing: 10,
                            children: [
                              // Left Section
                              ResponsiveRowColumnItem(
                                rowFlex: 3,
                                child: Column(
                                  children: [
                                    // Row 1: Task Card + Book Venue
                                    ResponsiveRowColumn(
                                      layout:
                                          isMobile
                                              ? ResponsiveRowColumnType.COLUMN
                                              : ResponsiveRowColumnType.ROW,
                                      rowMainAxisAlignment:
                                          MainAxisAlignment.start,
                                      rowCrossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      columnSpacing: 10,
                                      rowSpacing: 10,
                                      children: [
                                        ResponsiveRowColumnItem(
                                          rowFlex: 1,
                                          child: Task(scaleFactor, isMobile),
                                        ),
                                        ResponsiveRowColumnItem(
                                          rowFlex: 2,
                                          child: TaskList(
                                            scaleFactor,
                                            isMobile,
                                          ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: 8 * scaleFactor),

                                    // Row 2: Three Cards
                                    ResponsiveRowColumn(
                                      layout:
                                          isMobile
                                              ? ResponsiveRowColumnType.COLUMN
                                              : ResponsiveRowColumnType.ROW,
                                      rowMainAxisAlignment:
                                          MainAxisAlignment.start,
                                      rowCrossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      columnSpacing: 10,
                                      rowSpacing: 10,
                                      children: [
                                        ResponsiveRowColumnItem(
                                          rowFlex: 1,
                                          child: Overdue(scaleFactor, isMobile),
                                        ),
                                        ResponsiveRowColumnItem(
                                          rowFlex: 1,
                                          child: Dday(scaleFactor, isMobile),
                                        ),
                                        ResponsiveRowColumnItem(
                                          rowFlex: 1,
                                          child: Details(scaleFactor, isMobile),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: 8 * scaleFactor),

                                    // Row 3: Timeline Card (Sembunyikan jika Client, opsional)
                                    if (widget.userRole == 'MANAJEMEN_WO')
                                      ResponsiveRowColumn(
                                        layout: ResponsiveRowColumnType.ROW,
                                        children: [
                                          ResponsiveRowColumnItem(
                                            rowFlex: 1,
                                            child: Attention(
                                              scaleFactor,
                                              isMobile,
                                            ),
                                          ),
                                        ],
                                      ),
                                  ],
                                ),
                              ),

                              // Right Section
                              ResponsiveRowColumnItem(
                                rowFlex: 1,
                                child: LatestActivity(scaleFactor, isMobile),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget Task(double scale, bool isMobile) {
    final effectiveScale = isMobile ? 1.0 : scale;
    return Container(
      padding: EdgeInsets.all(14 * effectiveScale),
      constraints: BoxConstraints(minHeight: 150 * effectiveScale),
      decoration: BoxDecoration(
        color: const Color(0xff917492),
        borderRadius: BorderRadius.circular(8),
      ),
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'images/task.png',
            width: 24 * scale,
            height: 24 * scale,
            color: Colors.white,
          ),
          SizedBox(height: 3 * scale),
          Text(
            '99', // Nanti bisa diganti data real
            style: TextStyle(
              fontSize: 32 * scale,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          Text(
            "Project's Tasks",
            style: TextStyle(
              fontSize: 16 * scale,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget Details(double scale, bool isMobile) {
    final effectiveScale = isMobile ? 1.0 : scale;
    return GestureDetector(
      onTap: () {
        if (dropdownValue != null) {
          widget.onNavigate?.call(
            Projectnavigator(selectedEvent: dropdownValue!),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please select project first')),
          );
        }
      },
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(16 * effectiveScale),
        constraints: BoxConstraints(minHeight: 150 * effectiveScale),
        decoration: BoxDecoration(
          color: const Color(0xffE673B2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Go To Project Details',
            style: TextStyle(
              fontSize: 24 * scale,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
            textAlign: TextAlign.left,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }

  Widget TaskList(double scale, bool isMobile) {
    final effectiveScale = isMobile ? 1.0 : scale;
    return Container(
      padding: EdgeInsets.all(14 * effectiveScale),
      constraints: BoxConstraints(minHeight: 150 * effectiveScale),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xffA0A0A0), width: 1),
      ),
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Tugas yang belum selesai',
            style: TextStyle(
              fontSize: 16 * scale,
              fontWeight: FontWeight.w500,
              color: Colors.black,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget Overdue(double scale, bool isMobile) {
    final effectiveScale = isMobile ? 1.0 : scale;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14 * effectiveScale),
      constraints: BoxConstraints(minHeight: 150 * effectiveScale),
      decoration: BoxDecoration(
        color: const Color(0xffDB6978),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '!',
            style: TextStyle(
              fontSize: 24 * scale,
              fontWeight: FontWeight.bold,
              color: const Color(0xffA40000),
            ),
          ),
          Text(
            '1',
            style: TextStyle(
              fontSize: 32 * scale,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          Text(
            "Deadline Overdue",
            style: TextStyle(
              fontSize: 16 * scale,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget Dday(double scale, bool isMobile) {
    final effectiveScale = isMobile ? 1.0 : scale;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14 * effectiveScale),
      constraints: BoxConstraints(minHeight: 150 * effectiveScale),
      decoration: BoxDecoration(
        color: const Color(0xffAF9FC1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'images/calendar.png',
            width: 24 * scale,
            height: 24 * scale,
            color: Colors.white,
          ),
          SizedBox(height: 3 * scale),
          Text(
            '15',
            style: TextStyle(
              fontSize: 32 * scale,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          Text(
            "D-Day",
            style: TextStyle(
              fontSize: 16 * scale,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget Attention(double scale, bool isMobile) {
    final effectiveScale = isMobile ? 1.0 : scale;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14 * effectiveScale),
      constraints: BoxConstraints(minHeight: 150 * effectiveScale),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xffA0A0A0), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Need Your Attention!',
            style: TextStyle(
              fontSize: 16 * scale,
              fontWeight: FontWeight.w500,
              color: Colors.black,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const Divider(color: Colors.grey, thickness: 1),
          Flexible(
            child: SingleChildScrollView(
              child: SuperBulletList(
                isOrdered: false,
                separator: Gap(8 * scale),
                items: [
                  Text(
                    'Book Venue - 12 days left',
                    style: TextStyle(fontSize: 14 * scale, color: Colors.black),
                  ),
                  Text(
                    'Contact Vendor - 10 days left',
                    style: TextStyle(fontSize: 14 * scale, color: Colors.black),
                  ),
                ],
                iconColor: Colors.black,
                iconSize: 6 * scale,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget LatestActivity(double scale, bool isMobile) {
    final effectiveScale = isMobile ? 1.0 : scale;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14 * effectiveScale),
      constraints: BoxConstraints(
        minHeight: isMobile ? 350 * scale : 480 * effectiveScale,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xffA0A0A0), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Latest Activity',
            style: TextStyle(
              fontSize: 16 * scale,
              fontWeight: FontWeight.w500,
              color: Colors.black,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const Divider(color: Colors.grey, thickness: 1),
          Flexible(
            child: SingleChildScrollView(
              child: SuperBulletList(
                isOrdered: false,
                separator: Gap(8 * scale),
                items: [
                  Text(
                    'Completed task "Design Homepage"',
                    style: TextStyle(fontSize: 14 * scale, color: Colors.black),
                  ),
                  Text(
                    'Added new member to Project Alpha',
                    style: TextStyle(fontSize: 14 * scale, color: Colors.black),
                  ),
                  Text(
                    'Updated deadline for Project Beta',
                    style: TextStyle(fontSize: 14 * scale, color: Colors.black),
                  ),
                ],
                iconColor: Colors.black,
                iconSize: 6 * scale,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
