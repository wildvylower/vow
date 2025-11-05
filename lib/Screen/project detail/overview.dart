import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:super_bullet_list/bullet_list.dart';
import 'package:gap/gap.dart';

class Overview extends StatefulWidget {
  const Overview({super.key});

  @override 
  State<Overview> createState() => overviewState();
}

class overviewState extends State<Overview>{

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;

    return SizedBox(
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Hitung scale factor berdasarkan lebar available
              final availableWidth = constraints.maxWidth;
              final scaleFactor = isMobile 
                  ? 1.0  // Full size untuk mobile
                  : (availableWidth / 1200).clamp(0.75, 1.0);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                ResponsiveRowColumn(
                layout: isMobile
                    ? ResponsiveRowColumnType.COLUMN
                    : ResponsiveRowColumnType.ROW,
                rowMainAxisAlignment: MainAxisAlignment.start,
                rowCrossAxisAlignment: CrossAxisAlignment.start,
                columnSpacing: 10,
                rowSpacing: 10,
                children: [
                  //row atas
                ResponsiveRowColumnItem(
                  rowFlex: 2,
                  child: EventDetails(scaleFactor, isMobile)
                  ),
                ResponsiveRowColumnItem(
                  rowFlex: 3,
                  child: ClientInfo(scaleFactor, isMobile)
                  )
                ],
                )
                
              
              ],);
              
            }
            )
    );
  }

//event details
  Widget EventDetails(double scale, bool isMobile){
    final effectiveScale = isMobile ? 1.0 : scale;
    return Container(
      padding: EdgeInsets.all(14 * effectiveScale),
      constraints: BoxConstraints(minHeight: 150 * effectiveScale),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Color(0xffA0A0A0), width: 1)
      ),
      width: double.infinity,
      child: 
      Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
        ClipRRect(
          child: Row(children: [
            Expanded(child:  Text('Event Details',
          style: GoogleFonts.montserrat(
                fontSize: isMobile ? 12 : 14 * effectiveScale,
                fontWeight: FontWeight.bold,),
                overflow: TextOverflow.ellipsis,
          ), 
          ),
        
          SizedBox(width: 10,),
          FaIcon(FontAwesomeIcons.pencil,
          size: isMobile ? 12 : 14 * effectiveScale,)
        ],),
        ),
        
        SizedBox(height : 20),
        Text('Pemberkatan :',
          style: GoogleFonts.montserrat(
                  fontSize: isMobile ? 12 : 14 * effectiveScale,
          ),    
        ),
         SuperBulletList(
          isOrdered: false,
          separator: Gap(8 * scale), // Atur spacing di sini
          items: [
            Text(
              'Gereja Pantekosta di Indonesia, Magelang',
              style: GoogleFonts.montserrat(
                fontSize: 14 * scale,
                color: Colors.black,
              ),
            ),
            Text(
              '18 Juni 2025 | 10:00 - 12:00',
              style: GoogleFonts.montserrat(
                fontSize: 14 * scale,
                color: Colors.black,
              ),
            ),
            
          ],
          iconColor: Colors.black,
          iconSize: 6 * scale,
        ),
      
        SizedBox(height : 20),
        Text('Resepsi :',
          style: GoogleFonts.montserrat(
                  fontSize: isMobile ? 12 : 14 * effectiveScale,
          ),    
        ),
        SuperBulletList(
          isOrdered: false,
          separator: Gap(8 * scale), // Atur spacing di sini
          items: [
            Text(
              'Gedung Serba Guna, Magelang',
              style: GoogleFonts.montserrat(
                fontSize: 14 * scale,
                color: Colors.black,
              ),
            ),
            Text(
              '18 Juni 2025 | 13:00 - 15:00',
              style: GoogleFonts.montserrat(
                fontSize: 14 * scale,
                color: Colors.black,
              ),
              overflow: TextOverflow.ellipsis,
            ),
            
          ],
          iconColor: Colors.black,
          iconSize: 6 * scale,
        ),
      ]
        )
        
      );
  }

  //client info
  Widget ClientInfo (double scale, bool isMobile){
    final effectiveScale = isMobile ? 1.0 : scale;
    return Container(
      padding: EdgeInsets.all(14 * effectiveScale),
      constraints: BoxConstraints(minHeight: 150 * effectiveScale),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Color(0xffA0A0A0), width: 1)
      ),
      width: double.infinity,
      child: 
        Column(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
        Row(children: [
          Expanded(child:  Text('Client Information',
          style: GoogleFonts.montserrat(
                fontSize: isMobile ? 12 : 14 * effectiveScale,
                fontWeight: FontWeight.bold,),
                overflow: TextOverflow.ellipsis,
          ),),
         
          SizedBox(width: 10,),
          FaIcon(FontAwesomeIcons.pencil,
          size: isMobile ? 12 : 14 * effectiveScale,),
          
        ],),
        SizedBox(height : 20),
          Text('Mempelai Pria: Adam Adam \nAyah: Adam Ayah \nIbu: Adam Ibu \nAdik: Adam Adik',
          style: GoogleFonts.montserrat(
                fontSize: isMobile ? 12 : 14 * effectiveScale,)
          ),
          Text('Mempelai Wanita: Eve Vev \nAyah: Vev Ayah \nIbu: Vev Ibu \nKakak: Eve Vev Eve \nAdik: Vev Eve',
          style: GoogleFonts.montserrat(
                fontSize: isMobile ? 12 : 14 * effectiveScale,),
                overflow: TextOverflow.ellipsis,
          ),
      ]
      )
      );
  }


}


