import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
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
          mainAxisAlignment: widget.currentIndex == 0 ? MainAxisAlignment.start : MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if(widget.currentIndex == 0) ...[
            if(ResponsiveBreakpoints.of(context).isTablet || ResponsiveBreakpoints.of(context).isDesktop) ...[
              Container(
              width: 500,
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
            
           SizedBox(width: 20),
           ElevatedButton.icon(
            onPressed: (){}, 
            label: AutoSizeText('Add New Event',
              style: GoogleFonts.montserrat(
                textStyle: const TextStyle(
                  fontSize: 14,
                  color: Colors.white,
                ),
              ),
              maxLines: 1,
              minFontSize: 10,
              maxFontSize: 18,
            ),
            icon: FaIcon(FontAwesomeIcons.plus, size: 14, color: Colors.white),
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xffF799BB),
              padding: EdgeInsets.symmetric(horizontal: 15, vertical: 20),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(5),
              ),
            ),
           ),
            ],

            
            //row profile 
SizedBox(width: ResponsiveBreakpoints.of(context).isMobile ? 100 :
                           ResponsiveBreakpoints.of(context).isTablet ? 100 : 150),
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
          ],
          
          
          if(widget.currentIndex != 0) ...[
            //row profile 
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
