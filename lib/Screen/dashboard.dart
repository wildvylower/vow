import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:vow_web/models/header.dart';
import 'package:google_fonts/google_fonts.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Header(),
            const SizedBox(height: 20),
            Padding(
              padding: ResponsiveBreakpoints.of(context).isMobile
                  ? const EdgeInsets.symmetric(horizontal: 20)
                  : ResponsiveBreakpoints.of(context).isTablet
                      ? const EdgeInsets.symmetric(horizontal: 70)
                      : const EdgeInsets.symmetric(horizontal: 90),
              child: Column(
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
                  AutoSizeText(
                    "Welcome back, Sumbul!",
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
                  const SizedBox(height: 30),
                  Row(
                    children: [
                      Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                                  height: ResponsiveBreakpoints.of(context).isMobile ? 100 :
                                           ResponsiveBreakpoints.of(context).isTablet ? 150 : 150,
                                  width: ResponsiveBreakpoints.of(context).isMobile ? 250 :
                                           ResponsiveBreakpoints.of(context).isTablet ? 600 : 800,
                                  child: Row(
                                    children: [
                                      Expanded(
                                        flex: 1,
                                        child: Container(
                                        decoration: BoxDecoration(
                                          color: Color(0xff917492),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Column(
                                         crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            AutoSizeText('99',
                                              style: GoogleFonts.montserrat(
                                                textStyle: const TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w500,
                                                  color: Colors.white,
                                                ),
                                              ),
                                              maxLines: 1,
                                              minFontSize: 14,
                                              maxFontSize: 32,
                                            ),
                                            ],
                                        ),
                                      ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Container(
                                          margin: EdgeInsets.only(left: 10),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(10),
                                            border: Border.all(
                                              color: Color(0xffA0A0A0),
                                              width: 1,
                                            ),
                                          ),
                                          child: Column(
                                           crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              AutoSizeText('Follow up tamu undangan',
                                                style: GoogleFonts.montserrat(
                                                  textStyle: const TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w500,
                                                    color: Colors.black,
                                                  ),
                                                ),
                                                maxLines: 1,
                                                minFontSize: 14,
                                                maxFontSize: 32,
                                              ),
                                            ],
                                      )
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                 Container(
                                  height: ResponsiveBreakpoints.of(context).isMobile ? 100 :
                                           ResponsiveBreakpoints.of(context).isTablet ? 120 : 120,
                                  width: ResponsiveBreakpoints.of(context).isMobile ? 250 :
                                           ResponsiveBreakpoints.of(context).isTablet ? 600 : 800,
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Container(
                                        margin: EdgeInsets.only(top: 10),
                                        decoration: BoxDecoration(
                                          color: Color(0xffDB6978),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Column(
                                         crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            AutoSizeText('150',
                                              style: GoogleFonts.montserrat(
                                                textStyle: const TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w500,
                                                  color: Colors.white,
                                                ),
                                              ),
                                              maxLines: 1,
                                              minFontSize: 14,
                                              maxFontSize: 32,
                                            ),
                                            ],
                                        ),
                                      ),
                                      ),
                                      SizedBox(width: 20),
                                      Expanded(
                                        child: Container(
                                        margin: EdgeInsets.only(top: 10),
                                        decoration: BoxDecoration(
                                          color: Color(0xffAF9FC1),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Column(
                                         crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            AutoSizeText('150',
                                              style: GoogleFonts.montserrat(
                                                textStyle: const TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w500,
                                                  color: Colors.white,
                                                ),
                                              ),
                                              maxLines: 1,
                                              minFontSize: 14,
                                              maxFontSize: 32,
                                            ),
                                            ],
                                        ),
                                      ),
                                      ),
                                      SizedBox(width: 20),
                                      Expanded(
                                        child: Container(
                                        margin: EdgeInsets.only(top: 10),
                                        decoration: BoxDecoration(
                                          color: Color(0xffE673B2),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Column(
                                         crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            AutoSizeText('150',
                                              style: GoogleFonts.montserrat(
                                                textStyle: const TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w500,
                                                  color: Colors.white,
                                                ),
                                              ),
                                              maxLines: 1,
                                              minFontSize: 14,
                                              maxFontSize: 32,
                                            ),
                                            ],
                                        ),
                                      ),
                                      ),
                                    ],
                                  ),
                                 )
                              ],
                            )
                          ],
                        ),
                    ],
                      )
            ),
                    ],
                  ),
            
            )
    );
    
  }
}
