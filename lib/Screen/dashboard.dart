
import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:vow_web/models/header.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:super_bullet_list/bullet_list.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:vow_web/models/projectNavigator.dart';
import 'package:gap/gap.dart';

class Dashboard extends StatefulWidget {
  final Function(Widget, {int? menuIndex})? onNavigate;
  
  const Dashboard({super.key, this.onNavigate});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  String? dropdownValue;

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
                    // Hitung scale factor berdasarkan lebar available
                    final availableWidth = constraints.maxWidth;
                    final scaleFactor = isMobile 
                        ? 1.0  // Full size untuk mobile
                        : (availableWidth / 1200).clamp(0.75, 1.0);
                    final mobileContainerWidth = isMobile ? constraints.maxWidth : null;
                    
                    return SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Header dengan Dashboard dan Dropdown
                          ResponsiveRowColumn(
                            layout: isMobile
                                ? ResponsiveRowColumnType.COLUMN
                                : ResponsiveRowColumnType.ROW,
                            rowMainAxisAlignment: MainAxisAlignment.spaceBetween,
                            columnSpacing: 20,
                            rowSpacing: 10,
                            children: [
                              ResponsiveRowColumnItem(
                                rowFlex: 1,
                                child: Container(
                                  width : double.infinity,
                                  child: 
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "Dashboard",
                                      style: GoogleFonts.montserrat(
                                        fontSize: 28 * scaleFactor,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.black,
                                      ),
                                    ),
                                    SizedBox(height: 10 * scaleFactor),
                                    Text(
                                      "Welcome back, Sumbul!",
                                      style: GoogleFonts.montserrat(
                                        fontSize: 16 * scaleFactor,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.black,
                                      ),
                                    ),
                                  ],
                                ),
                                )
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
                                      labelStyle: TextStyle(fontSize: 16 * scaleFactor),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(5),
                                        borderSide: BorderSide(color: Colors.grey),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(5),
                                        borderSide: BorderSide(color: Colors.grey),
                                      ),
                                    ),
                                    child: DropdownButtonHideUnderline(
                                      child: DropdownButton(
                                        value: dropdownValue,
                                        isExpanded: true,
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
                                        items: [
                                          DropdownMenuItem<String>(
                                            value: 'Adam and Eve',
                                            child: Text('Adam and Eve\'s Wedding'),
                                          ),
                                          DropdownMenuItem<String>(
                                            value: 'John and Jane',
                                            child: Text('John and Jane\'s Wedding'),
                                          ),
                                        ],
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
                            layout: isMobile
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
                                      layout: isMobile
                                          ? ResponsiveRowColumnType.COLUMN
                                          : ResponsiveRowColumnType.ROW,
                                      rowMainAxisAlignment: MainAxisAlignment.start,
                                      rowCrossAxisAlignment: CrossAxisAlignment.start,
                                      columnSpacing: 10,
                                      rowSpacing: 10,
                                      children: [
                                        ResponsiveRowColumnItem(
                                          rowFlex: 1,
                                          child: Task(scaleFactor, isMobile),
                                        ),
                                        ResponsiveRowColumnItem(
                                          rowFlex: 2,
                                          child: TaskList(scaleFactor, isMobile),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: 8 * scaleFactor),

                                    // Row 2: Three Cards
                                    ResponsiveRowColumn(
                                      layout: isMobile
                                          ? ResponsiveRowColumnType.COLUMN
                                          : ResponsiveRowColumnType.ROW,
                                      rowMainAxisAlignment: MainAxisAlignment.start,
                                      rowCrossAxisAlignment: CrossAxisAlignment.start,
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

                                    // Row 3: Timeline Card
                                    ResponsiveRowColumn(
                                      layout: ResponsiveRowColumnType.ROW,
                                      children: [
                                        ResponsiveRowColumnItem(
                                          rowFlex: 1,
                                          child: Attention(scaleFactor, isMobile),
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
                          SizedBox(height: 20),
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
    final effectiveScale = isMobile ? 1.0 : scale; //supaya kl di mobile gak terlalu kecil
    return Container(
      padding: EdgeInsets.all(14 * effectiveScale),
      constraints: BoxConstraints(minHeight: 150 * effectiveScale),
      decoration: BoxDecoration(
        color: Color(0xff917492),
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
            '99',
            style: GoogleFonts.montserrat(
              fontSize: 32 * scale,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          Text(
            "Project's Tasks",
            style: GoogleFonts.montserrat(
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

  Widget TaskList(double scale, bool isMobile) {
    final effectiveScale = isMobile ? 1.0 : scale;
    return Container(
      padding: EdgeInsets.all(14 * effectiveScale),
      constraints: BoxConstraints(minHeight: 150 * effectiveScale),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Color(0xffA0A0A0), width: 1),
      ),
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'book venue',
            style: GoogleFonts.montserrat(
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
        color: Color(0xffDB6978),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '!',
            style: GoogleFonts.montserrat(
              fontSize: 24 * scale,
              fontWeight: FontWeight.bold,
              color: Color(0xffA40000),
            ),
          ),
          Text(
            '99',
            style: GoogleFonts.montserrat(
              fontSize: 32 * scale,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          Text(
            "Deadline Overdue",
            style: GoogleFonts.montserrat(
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
        color: Color(0xffAF9FC1),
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
            '99',
            style: GoogleFonts.montserrat(
              fontSize: 32 * scale,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          Text(
            "D-Day",
            style: GoogleFonts.montserrat(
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
        // callback onNavigate dari Sidebar
        widget.onNavigate?.call(
          Projectnavigator(
            selectedEvent: dropdownValue!,
           
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Please select project')),
        );
      }
    },
    child: Container(
      width: double.infinity,
      padding: EdgeInsets.all(16 * effectiveScale),
      constraints: BoxConstraints(minHeight: 150 * effectiveScale),
      decoration: BoxDecoration(
        color: Color(0xffE673B2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          'Go To Project Details',
          style: GoogleFonts.montserrat(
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

  Widget Attention(double scale, bool isMobile) {
    final effectiveScale = isMobile ? 1.0 : scale;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14 * effectiveScale),
      constraints: BoxConstraints(minHeight: 150 * effectiveScale),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Color(0xffA0A0A0), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Need Your Attention!',
            style: GoogleFonts.montserrat(
              fontSize: 16 * scale,
              fontWeight: FontWeight.w500,
              color: Colors.black,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Divider(color: Colors.grey, thickness: 1),
          Flexible(
            child: SingleChildScrollView(
              child: SuperBulletList(
                isOrdered: false,
                separator: Gap(8 * scale), // Atur spacing di sini
                items: [
                  Text(
                    'Book Venue - 12 days left',
                    style: GoogleFonts.montserrat(
                      fontSize: 14 * scale,
                      color: Colors.black,
                    ),
                  ),
                  Text(
                    'Contact Vendor - 10 days left',
                    style: GoogleFonts.montserrat(
                      fontSize: 14 * scale,
                      color: Colors.black,
                    ),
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
        border: Border.all(color: Color(0xffA0A0A0), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Latest Activity',
            style: GoogleFonts.montserrat(
              fontSize: 16 * scale,
              fontWeight: FontWeight.w500,
              color: Colors.black,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Divider(color: Colors.grey, thickness: 1),
          Flexible(
            child: SingleChildScrollView(
              child: SuperBulletList(
                isOrdered: false,
                separator: Gap(8 * scale), // Atur spacing di sini
                items: [
                  Text(
                    'Completed task "Design Homepage"',
                    style: GoogleFonts.montserrat(
                      fontSize: 14 * scale,
                      color: Colors.black,
                    ),
                  ),
                  Text(
                    'Added new member to Project Alpha',
                    style: GoogleFonts.montserrat(
                      fontSize: 14 * scale,
                      color: Colors.black,
                    ),
                  ),
                  Text(
                    'Updated deadline for Project Beta',
                    style: GoogleFonts.montserrat(
                      fontSize: 14 * scale,
                      color: Colors.black,
                    ),
                  ),
                  Text(
                    'Commented on task "Fix Bug #123"',
                    style: GoogleFonts.montserrat(
                      fontSize: 14 * scale,
                      color: Colors.black,
                    ),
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