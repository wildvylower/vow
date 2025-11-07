import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:vow_web/models/header.dart';
import 'package:vow_web/Screen/project detail/overview.dart';
import 'package:vow_web/Screen/project detail/task.dart';
import 'package:vow_web/Screen/project detail/vendorDocuments.dart';
import 'package:vow_web/Screen/project detail/budgets.dart';
import 'package:vow_web/Screen/project detail/guidebook.dart';

class Projectnavigator extends StatefulWidget {
  final String? selectedEvent;
  
  const Projectnavigator({super.key, required this.selectedEvent});

  @override
  State<Projectnavigator> createState() => ProjectState();
}

class ProjectState extends State<Projectnavigator> {
  int project_index = 0;

  final List<Widget> projectDetails = [
    Overview(),
    Task(),
    Budgets(),
    VendorDocs(),
    Guidebook(),
  ];
  // List screen project detail
  final List<Map<String, dynamic>> _navItems = [
    {'title': 'Overview', 'index': 0},
    {'title': 'Task', 'index': 1},
    {'title': 'Budgets', 'index': 2},
    {'title': 'Vendor & Documents', 'index': 3},
    {'title': 'Guidebook', 'index': 4},
  ];

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final isTablet = ResponsiveBreakpoints.of(context).isTablet;
    
    // Responsive padding
    final horizontalPadding = isMobile ? 20.0 : (isTablet ? 70.0 : 90.0);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SizedBox(
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final availableWidth = constraints.maxWidth;
              final scaleFactor = isMobile 
                  ? 1.0  // Full size untuk mobile
                  : (availableWidth / 1200).clamp(0.75, 1.0);

              return Column(
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Header(),
                  SizedBox(height: 20),
                  
                  // Header project
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            "Wedding ${widget.selectedEvent!}",
                            style: GoogleFonts.montserrat(
                              fontSize: isMobile ? 20 : 28 * scaleFactor,
                              fontWeight: FontWeight.w500,
                              color: Colors.black,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        SizedBox(width: 20),
                        FaIcon(
                          FontAwesomeIcons.ellipsis,
                          size: isMobile ? 18 : 24 * scaleFactor,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 10),
                  
                  // Client info
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                    child: ResponsiveRowColumn(
                      layout: isMobile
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
                            "Client : ${widget.selectedEvent!} | Date : 18 June 2025",
                            style: GoogleFonts.montserrat(
                              fontSize: isMobile ? 14 : 14 * scaleFactor,
                              fontWeight: FontWeight.w500,
                              color: Colors.black,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis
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
                            '14 Days Left',
                            style: GoogleFonts.montserrat(
                              color: Colors.white,
                              fontSize: 11 * scaleFactor,
                            ),
                            maxLines: 1,
                          ),
                        ),)
                        
                      ],
                    ),
                  ),
                  SizedBox(height: 20),

                  // Navbar (Horizontal) dan Divider
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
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
                  
                  // Content area (tambahkan konten sesuai index)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical : 10),
                      child: Center(
                        child: projectDetails[project_index]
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
  }

  Widget _buildNavbarRow(double scaleFactor, bool isMobile) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: _navItems.map((item) {
        bool isActive = project_index == item['index'];
        return GestureDetector(
          onTap: () {
            setState(() {
              project_index = item['index'];
            });
          },
          child: Container(
            width: 210* scaleFactor,
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 12 : 20 * scaleFactor,
              vertical: 8 * scaleFactor,
            ),
            decoration: BoxDecoration(
              color: isActive ? Color(0xffF799BB) : Colors.transparent,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(6),
              ),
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
}