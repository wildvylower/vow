import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:google_fonts/google_fonts.dart';

class Header extends StatefulWidget {
  final int currentIndex;
  const Header({super.key, required this.currentIndex});

  @override
  _HeaderState createState() => _HeaderState();
}
//dummy
class _HeaderState extends State<Header> {
String? dropdownValue;

@override
  Widget build(BuildContext context) {
    return 
    Container(
        width: double.infinity,
        height: 80, 
        
      decoration: BoxDecoration(
        color: Colors.white,
      boxShadow: [
        BoxShadow(
          color : Color(0x10000000),
          spreadRadius: 0.5,
          blurRadius: 10,
          offset: Offset(0, 8), 
        ),
      ],
      ),
        child: Padding(padding: ResponsiveBreakpoints.of(context).isMobile
                  ? const EdgeInsets.symmetric(horizontal: 20)
                  : ResponsiveBreakpoints.of(context).isTablet
                      ? const EdgeInsets.symmetric(horizontal: 40)
                      : const EdgeInsets.symmetric(horizontal: 60),
        child : LayoutBuilder(
                        builder: (context, constraints) {
                           constraints.maxWidth;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child : ConstrainedBox(constraints: BoxConstraints(
            minWidth: constraints.maxWidth,),
          // row project name
          child: Row(
          mainAxisAlignment:  MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            CircleAvatar(
                    radius: ResponsiveBreakpoints.of(context).isMobile ? 16 :
                           ResponsiveBreakpoints.of(context).isTablet ? 16 : 18,
                    backgroundImage: AssetImage('images/profile.jpg'),
                    
                  ),
            if(ResponsiveBreakpoints.of(context).isTablet || ResponsiveBreakpoints.of(context).isDesktop)...[
              SizedBox(width: 10),
              AutoSizeText(
                "Muhamad Sumbul",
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
            ]
          ]
          
            )
          )
        );
        
                        }
        )
          
        )
        );
      
        
  }
}
