import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:vow_web/models/header.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bulleted_list/bulleted_list.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class Dashboard extends StatefulWidget {
  final int currentIndex;
  const Dashboard({super.key, required this.currentIndex});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  String? dropdownValue;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Header(currentIndex: widget.currentIndex,),
            const SizedBox(height: 20),
            //konten dashboard
            Expanded(
              child: Padding(
                padding: ResponsiveBreakpoints.of(context).isMobile
                    ? const EdgeInsets.symmetric(horizontal: 20)
                    : ResponsiveBreakpoints.of(context).isTablet
                        ? const EdgeInsets.symmetric(horizontal: 70)
                        : const EdgeInsets.symmetric(horizontal: 90),
                child: Column( //layout dashboard disusun ke bawah
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final mobileContainerWidth = ResponsiveBreakpoints.of(context).isMobile
                              ? constraints.maxWidth 
                              : null;

                          return SingleChildScrollView(
                            child: Column( 
                              children: [
                                ResponsiveRowColumn(
                                  layout: ResponsiveBreakpoints.of(context).isMobile
                                      ? ResponsiveRowColumnType.COLUMN
                                      : ResponsiveRowColumnType.ROW,
                                  rowMainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  columnMainAxisAlignment: MainAxisAlignment.start,
                                  rowSpacing: 10,
                                  columnSpacing: 10,
                                  children: [
                                //dashboard dan select project 
                                ResponsiveRowColumnItem(
                                rowFlex: 1,
                                child: 
                                Container(
                                  width: ResponsiveBreakpoints.of(context).isMobile
                                      ? mobileContainerWidth
                                      : constraints.maxWidth * 0.5,
                                child : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    AutoSizeText(
                                  "Dashboard",
                                  style: GoogleFonts.montserrat(
                                    textStyle: const TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.black,
                                    ),
                                  ),
                                  maxLines: 1,
                                  minFontSize: 14,
                                  maxFontSize: 32,
                                ),
                                SizedBox(height: 10),   
                                AutoSizeText(
                                  "Welcome back, Sumbul!",
                                  textAlign: ResponsiveBreakpoints.of(context).isMobile
                                      ? TextAlign.start
                                      : TextAlign.end,
                                  style: GoogleFonts.montserrat(
                                    textStyle: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                color: Colors.black,
                                  ),
                                ),
                                maxLines: 1,
                                minFontSize: 10,
                                maxFontSize: 18,
                              ),
                            ],)
                                )
                            
                              ),

                        ResponsiveRowColumnItem(
                          rowFlex: 2,
                          child:
                          Container(
                            width: ResponsiveBreakpoints.of(context).isMobile
                                ? mobileContainerWidth
                                : constraints.maxWidth * 0.5,
                                height: 40,
                                child: 
                                InputDecorator(decoration: InputDecoration(
                              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              labelText: 'Select Event',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(5),
                                borderSide: BorderSide(color: Colors.grey),
                              ),
                            ),
                            child: DropdownButtonHideUnderline(
                                child: DropdownButton(
                                value: dropdownValue,
                                isExpanded : true,
                                icon : FaIcon(FontAwesomeIcons.chevronDown, size: 16, color: Colors.grey),
                                items: [
                                  DropdownMenuItem<String>(
                                    value: 'event1',
                                    child: Text('Adam and Eve\'s Wedding'),
                                  ),
                                  DropdownMenuItem<String>(
                                    value: 'event2',
                                    child: Text('John and Jane\'s Wedding'),
                                  ),
                                ],
                                onChanged: (value) {
                                  setState(() {
                                    dropdownValue = value;
                                  });
                                },
                              ),
                              )
                              
                            )
                            ),
                              
                          )
                                  ]
                          ),
                           
                            SizedBox(height: 20),

                                ResponsiveRowColumn(
                                  rowMainAxisAlignment:
                                      MainAxisAlignment.start,
                                  columnMainAxisAlignment: MainAxisAlignment.start,
                                  columnSpacing: 10,
                                  rowSpacing: 10,
                                  layout: ResponsiveBreakpoints.of(context).isMobile
                                      ? ResponsiveRowColumnType.COLUMN
                                      : ResponsiveRowColumnType.ROW,
                                  children: [
                                   //sebelah kiri
                                    ResponsiveRowColumnItem(
                                      rowFlex: 3,
                                      child: Column(
                                        children: [
                                          // sebelah kiri dibagi lagi, kalo bukan mobile bentukan row, kalo mobile kebawah biasa
                                          ResponsiveRowColumn(
                                            rowMainAxisAlignment:
                                                MainAxisAlignment.start, 
                                            rowCrossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            columnSpacing: 5,
                                            rowSpacing: 10,
                                            layout: ResponsiveBreakpoints.of(context)
                                                    .isMobile
                                                ? ResponsiveRowColumnType.COLUMN
                                                : ResponsiveRowColumnType.ROW,
                                            children: [
                                              //atas 1
                                              ResponsiveRowColumnItem(
                                                rowFlex: 1,
                                                child: Container(
                                                  margin: ResponsiveBreakpoints.of(context).isMobile 
                                                      ? EdgeInsets.only(bottom: 10)
                                                      : EdgeInsets.only(right: 2),
                                                  padding: const EdgeInsets.all(20),
                                                  width: ResponsiveBreakpoints.of(context).isMobile
                                                      ? mobileContainerWidth
                                                      : (constraints.maxWidth * 0.3),
                                                  height:
                                                      150,
                                                  decoration: BoxDecoration(
                                                    color: Color(0xff917492),
                                                    borderRadius:
                                                        BorderRadius.circular(10),
                                                  ),
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment.start,
                                                    children: [
                                                      Image.asset(
                                                        'images/task.png',
                                                        width: 30,
                                                        height: 30,
                                                        color: Colors.white,
                                                      ),
                                                      AutoSizeText(
                                                        '99',
                                                        style: GoogleFonts.montserrat(
                                                          textStyle: const TextStyle(
                                                            fontSize: 36,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            color: Colors.white,
                                                          ),
                                                        ),
                                                        maxLines: 1,
                                                        minFontSize: 16,
                                                        maxFontSize: 36,
                                                      ),
                                                      AutoSizeText(
                                                        "Project's Tasks",
                                                        style: GoogleFonts.montserrat(
                                                          textStyle: const TextStyle(
                                                            fontSize: 16,
                                                            fontWeight:
                                                                FontWeight.w500,
                                                            color: Colors.white,
                                                          ),
                                                        ),
                                                        maxLines: 1,
                                                        minFontSize: 10,
                                                        maxFontSize: 20,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                              //atas 2
                                              ResponsiveRowColumnItem(
                                                rowFlex: ResponsiveBreakpoints.of(context).isMobile ? 1 : 2,  // Adjust flex based on screen size
                                                child: Container(
                                                  padding: const EdgeInsets.all(20),
                                                  margin: ResponsiveBreakpoints.of(context).isMobile 
                                                      ? EdgeInsets.only(bottom: 10)
                                                      : EdgeInsets.only(right: 2),
                                                  width: ResponsiveBreakpoints.of(context).isMobile
                                                      ? mobileContainerWidth
                                                      : (constraints.maxWidth * 0.68),
                                                  height:150,
                                                  decoration: BoxDecoration(
                                                    color: Colors.white,
                                                    borderRadius:
                                                        BorderRadius.circular(10),
                                                    border: Border.all(
                                                      color: Color(0xffA0A0A0),
                                                      width: 1,
                                                    ),
                                                  ),
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment.start,
                                                    children: [
                                                      AutoSizeText(
                                                        'book venue',
                                                        style: GoogleFonts.montserrat(
                                                          textStyle: const TextStyle(
                                                            fontSize: 16,
                                                            fontWeight:
                                                                FontWeight.w500,
                                                            color: Colors.black,
                                                          ),
                                                        ),
                                                        maxLines: 1,
                                                        minFontSize: 10,
                                                        maxFontSize: 20,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 5),
                                          // tengah 1
                                          ResponsiveRowColumn(
                                            rowMainAxisAlignment:
                                                MainAxisAlignment.start,
                                            rowCrossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            columnSpacing: 5,
                                            rowSpacing: 10,
                                            layout: ResponsiveBreakpoints.of(context)
                                                    .isMobile
                                                ? ResponsiveRowColumnType.COLUMN
                                                : ResponsiveRowColumnType.ROW,
                                            children: [
                                              ResponsiveRowColumnItem(
                                                rowFlex: 1,
                                                child: Container(
                                                  padding: const EdgeInsets.all(20),
                                                  margin: ResponsiveBreakpoints.of(context).isMobile 
                                                      ? EdgeInsets.only(bottom: 10)
                                                      : EdgeInsets.only(right: 2),
                                                  width: ResponsiveBreakpoints.of(context).isMobile
                                                      ? mobileContainerWidth
                                                      : (constraints.maxWidth * 0.24), // (~33% of 75%)
                                                  height: 150,
                                                  decoration: BoxDecoration(
                                                    color: Color(0xffDB6978),
                                                    borderRadius:
                                                        BorderRadius.circular(10),
                                                  ),
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment.start,
                                                    children: [
                                                      AutoSizeText(
                                                        '!',
                                                        style: GoogleFonts.montserrat(
                                                          textStyle: const TextStyle(
                                                            fontSize: 30,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            color: Color(0xffA40000),
                                                          ),
                                                        ),
                                                        maxLines: 1,
                                                        minFontSize: 28,
                                                        maxFontSize: 32,
                                                      ),
                                                      AutoSizeText(
                                                        '99',
                                                        style: GoogleFonts.montserrat(
                                                          textStyle: const TextStyle(
                                                            fontSize: 32,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            color: Colors.white,
                                                          ),
                                                        ),
                                                        maxLines: 1,
                                                        minFontSize: 16,
                                                        maxFontSize: 34,
                                                      ),
                                                       AutoSizeText(
                                                        "Deadline Overdue",
                                                        style: GoogleFonts.montserrat(
                                                          textStyle: const TextStyle(
                                                            fontSize: 14,
                                                            fontWeight:
                                                                FontWeight.w500,
                                                            color: Colors.white,
                                                          ),
                                                        ),
                                                        maxLines: 2,
                                                        minFontSize: 10,
                                                        maxFontSize: 16,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                              //tengah 2
                                              ResponsiveRowColumnItem(
                                                rowFlex: 1,
                                                child: Container(
                                                  margin: ResponsiveBreakpoints.of(context).isMobile 
                                                      ? EdgeInsets.only(bottom: 10)
                                                      : EdgeInsets.only(right: 2),
                                                  padding: EdgeInsets.all(20), 
                                                  width: ResponsiveBreakpoints.of(context).isMobile 
                                                      ? mobileContainerWidth
                                                      : (constraints.maxWidth * 0.24), // (~33% of 75%)
                                                  height: 150,
                                                  decoration: BoxDecoration(
                                                    color: Color(0xffAF9FC1),
                                                    borderRadius:
                                                        BorderRadius.circular(10),
                                                  ),
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment.start,
                                                    children: [
                                                      Image.asset(
                                                        'images/calendar.png',
                                                        width: 30,
                                                        height: 30,
                                                        color: Colors.white,
                                                      ),
                                                      AutoSizeText(
                                                        '99',
                                                        style: GoogleFonts.montserrat(
                                                          textStyle: const TextStyle(
                                                            fontSize: 32,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            color: Colors.white,
                                                          ),
                                                        ),
                                                        maxLines: 1,
                                                        minFontSize: 16,
                                                        maxFontSize: 34,
                                                      ),
                                                      AutoSizeText(
                                                        "D-Day",
                                                        style: GoogleFonts.montserrat(
                                                          textStyle: const TextStyle(
                                                            fontSize: 14,
                                                            fontWeight:
                                                                FontWeight.w500,
                                                            color: Colors.white,
                                                          ),
                                                        ),
                                                        maxLines: 2,
                                                        minFontSize: 10,
                                                        maxFontSize: 16,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                              //tengah 3
                                              ResponsiveRowColumnItem(
                                                rowFlex: 1,
                                                child: Container(
                                                 margin: EdgeInsets.only(bottom: ResponsiveBreakpoints.of(context).isMobile ? 10 : 0),
                                                  padding: EdgeInsets.all(20),
                                                  width: ResponsiveBreakpoints.of(context).isMobile 
                                                      ? mobileContainerWidth
                                                      : (constraints.maxWidth * 0.24), // (~33% of 75%)
                                                  height: 150,
                                                  decoration: BoxDecoration(
                                                    color: Color(0xffE673B2),
                                                    borderRadius:
                                                        BorderRadius.circular(10),
                                                  ),
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment.start,
                                                        mainAxisAlignment: MainAxisAlignment.center,
                                                    children: [
                                                      AutoSizeText(
                                                        'Go To Project Details',
                                                        style: GoogleFonts.montserrat(
                                                          textStyle: const TextStyle(
                                                            fontSize: 24,
                                                            fontWeight:
                                                                FontWeight.w500,
                                                            color: Colors.white,
                                                          ),
                                                        ),
                                                        maxLines: 3,
                                                        minFontSize: 10,
                                                        maxFontSize: 28,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ) ,
                                          const SizedBox(height: 5),
                                         ResponsiveRowColumn(
                                            rowMainAxisAlignment:
                                                MainAxisAlignment.start,
                                            rowCrossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            columnSpacing: 5,
                                            rowSpacing: 20,
                                            layout: ResponsiveBreakpoints.of(context)
                                                    .isMobile
                                                ? ResponsiveRowColumnType.COLUMN
                                                : ResponsiveRowColumnType.ROW,
                                            children: [
                                              // bawah full width
                                              ResponsiveRowColumnItem(
                                                rowFlex: 1,
                                                child: Container(
                                                  padding: const EdgeInsets.all(20),
                                                  margin: EdgeInsets.only(bottom: ResponsiveBreakpoints.of(context).isMobile ? 10 : 0),
                                                  width: ResponsiveBreakpoints.of(context).isMobile
                                                      ? mobileContainerWidth
                                                      : (constraints.maxWidth * 0.95), // full width of left section
                                                  height: 150,
                                                  decoration: BoxDecoration(
                                                    color: Colors.white,
                                                    borderRadius:
                                                        BorderRadius.circular(10),
                                                    border: Border.all(
                                                      color: Color(0xffA0A0A0),
                                                      width: 1,
                                                    ),
                                                  ),
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment.start,
                                                    children: [
                                                      AutoSizeText(
                                                        'Project Timeline',
                                                        style: GoogleFonts.montserrat(
                                                          textStyle: const TextStyle(
                                                            fontSize: 16,
                                                            fontWeight:
                                                                FontWeight.w500,
                                                            color: Colors.black,
                                                          ),
                                                        ),
                                                        maxLines: 1,
                                                        minFontSize: 10,
                                                        maxFontSize: 20,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    // Kanan 
                                    ResponsiveRowColumnItem(
                                      rowFlex: 1,
                                      child: Container(
                                        padding: const EdgeInsets.all(20),
                                        width: ResponsiveBreakpoints.of(context).isMobile
                                            ? mobileContainerWidth
                                            : (constraints.maxWidth * 0.3), // 25% of total width
                                        height: ResponsiveBreakpoints.of(context).isMobile ? 420 : 460, // Match left section height
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(10),
                                          border: Border.all(
                                            color: Color(0xffA0A0A0),
                                            width: 1,
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            AutoSizeText(
                                              'Latest Activity',
                                              style: GoogleFonts.montserrat(
                                                textStyle: const TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w500,
                                                  color: Colors.black,
                                                ),
                                              ),
                                              maxLines: 1,
                                              minFontSize: 10,
                                              maxFontSize: 20,
                                            ),
                                            Divider(
                                              color: Colors.grey,
                                              thickness: 1,
                                            ),
                                            Expanded(
                                              child: SingleChildScrollView(
                                                child:
                                            BulletedList(
                                              
                                              bullet: Icon(
                                                Icons.circle,
                                                size: 8,
                                                color: Colors.black,
                                              ),
                                              listItems: [
                                                'Completed task "Design Homepage"',
                                                'Added new member to Project Alpha',
                                                'Updated deadline for Project Beta',
                                                'Commented on task "Fix Bug #123"',
                                              ],
                                              style: GoogleFonts.montserrat(
                                                textStyle: const TextStyle(
                                                  fontSize: 16,
                                                  color: Colors.black,
                                                ),
                                              ),
                                      
                                            ),
                                              ),
                                            )
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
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
}
