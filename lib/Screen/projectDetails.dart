import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:vow_web/models/header.dart';

class Projectdetails extends StatefulWidget{
  final String? selectedEvent;
  
  const Projectdetails({super.key, required this.selectedEvent});

  @override
  State<Projectdetails> createState() => ProjectState();
  

}

class ProjectState extends State<Projectdetails> {

  @override
 
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final isTablet = ResponsiveBreakpoints.of(context).isTablet;
    
    // Responsive padding
    final horizontalPadding = isMobile ? 20.0 : (isTablet ? 70.0 : 90.0);

    return Scaffold(
      backgroundColor: Colors.white,
      body : SafeArea(
        child: SizedBox(
          width : double.infinity,
          child: LayoutBuilder(builder: (context, constraints){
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
                Padding(padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                child : Text("Wedding " + widget.selectedEvent!,
                style: GoogleFonts.montserrat(
                        fontSize: isMobile ? 28 : 28 * scaleFactor,
                        fontWeight: FontWeight.w500,
                        color: Colors.black,
                      ),
                ),
                ),
                SizedBox(height: 10,),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                  child : 
                   Row(
                    children: [
                      Text("Client : " + widget.selectedEvent! + " | Date : 18 June 2025", //nnt tanggal sesuaikan sm database
                        style: GoogleFonts.montserrat(
                          fontSize: isMobile ? 16 : 16 * scaleFactor,
                          fontWeight: FontWeight.w500,
                          color: Colors.black,
                      ),
                ),
                      SizedBox(width: 4 *scaleFactor),
                      Container(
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
                        ),
                      SizedBox(width: 8 *scaleFactor),
                      FaIcon(FontAwesomeIcons.pencil,
                      )
                    ],
                  
                )
                )
        
                
              ],
          );
          })
          
          
        ))
    );
    }
  }
