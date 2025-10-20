import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:vow_web/Screen/dashboard.dart';
import 'package:vow_web/Screen/budget.dart';
import 'package:vow_web/Screen/progress.dart';
import 'package:vow_web/Screen/guidebook.dart';
import 'package:vow_web/Screen/event.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:google_fonts/google_fonts.dart';

class Sidebar extends StatefulWidget {
  const Sidebar({super.key});

  @override
  _SidebarState createState() => _SidebarState();
}

class _SidebarState extends State<Sidebar> {
  int active_index = 0;
  
  // Define screens array
  final List<Widget> screens = [
    Dashboard(),
    Event(),
    Progress(),
    Budget(),
    Guidebook(),
  ];

  final List<Map<String, dynamic>> _navItems = [
    {'image' : 'images/Home.png', 'title' : 'Dashboard', 'index': 0},
    {'image' : 'images/project.png', 'title' : 'My Projects', 'index': 1},
    {'image' : 'images/task.png', 'title' : 'Task',  'index': 2},
    {'image' : 'images/vendor.png', 'title': 'Vendors',  'index': 3},
    {'image' : 'images/report.png', 'title' : 'Report', 'index': 4},
    {'image' : 'images/Settings.png', 'title' : 'Settings', 'index': 5},
  ];
  bool menuIsOpen = false;


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Padding(padding: EdgeInsets.only(
            left:50
          ),
          child: Positioned.fill(
            child: screens[active_index],),
          ),
          
          if (menuIsOpen)
          AnimatedOpacity(
          duration: const Duration(milliseconds: 300),
          opacity: 0.5, 
          child: GestureDetector(
            onTap: () {
              setState(() {
                menuIsOpen = false;
              });
            },
            child: Container(
              color: Colors.black, 
            ),
          ),
        ),
          GestureDetector(
            onTap: (){
              setState((){
                menuIsOpen = !menuIsOpen;
              });
            },
            child:
            ColoredBox(
              color: Color(0xffF799BB),
            
              child: AnimatedPositioned(
                left: 0,
                top: 0,
                bottom: 0,
                duration: Durations.medium4,
                curve: Curves.fastOutSlowIn,
                child: SizedBox(
                  width: menuIsOpen ? (ResponsiveBreakpoints.of(context).isMobile ? 200 :
                           ResponsiveBreakpoints.of(context).isTablet ? 100 : 210) 
                          : (ResponsiveBreakpoints.of(context).isMobile ? 60 :
                           ResponsiveBreakpoints.of(context).isTablet ? 40 : 50
                ),
                child : menuIsOpen ? SafeArea(child: 
              
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                  SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 15),
                    child:
                  CircleAvatar(
                    radius: ResponsiveBreakpoints.of(context).isMobile ? 16 :
                           ResponsiveBreakpoints.of(context).isTablet ? 16 : 18,
                    backgroundImage: AssetImage('images/profile.jpg'),
                    
                  ),
                  ),
                  SizedBox(height: 30),
                 ... _navItems.map((item){
                  bool isActive = active_index == item['index'];
                  return GestureDetector(
                    onTap : (){
                      setState((){
                        active_index = item['index'];
                      }
                      );
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: 10, horizontal: 15),
                      
                      width: ResponsiveBreakpoints.of(context).isMobile ? 150 :
                           ResponsiveBreakpoints.of(context).isTablet ? 70 : 180,
                      decoration: BoxDecoration(
                        color: isActive ? Color(0xffFFAFCC) : Colors.transparent,
                        borderRadius: BorderRadius.only(
                          topRight: Radius.circular(10),
                          bottomRight: Radius.circular(10),
                      ),),
                      child : Row(children: [
                        Image.asset(
                           item['image'],
                           width: ResponsiveBreakpoints.of(context).isMobile ? 24 :
                           ResponsiveBreakpoints.of(context).isTablet ? 28 : 32,
                           height: ResponsiveBreakpoints.of(context).isMobile ? 24 :
                           ResponsiveBreakpoints.of(context).isTablet ? 28 : 32,
                           color: isActive? Colors.white : Color(0xffFFDAE7),
                      ),
                      AutoSizeText(item['title'],
                        style: GoogleFonts.montserrat(
                          color: isActive? Colors.white : Color(0xffFFDAE7),
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        minFontSize: 10,
                        maxFontSize: 18,
                      ),
                      ],)
                    ),
                  );

                 }) .toList()
                ],)) : SafeArea(child: 
                
                Column(
                  children: [
                    SizedBox(height: 20),
                    Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 15, ),
                    child:
                    CircleAvatar(
                    radius: ResponsiveBreakpoints.of(context).isMobile ? 16 :
                           ResponsiveBreakpoints.of(context).isTablet ? 16 : 18,
                    backgroundImage: AssetImage('images/profile.jpg'),
                    
                  ),
                  ),
                    SizedBox(height: 30),
                    ... _navItems.map((item){
                  bool isActive = active_index == item['index'];
                  return GestureDetector(
                    onTap : (){
                      setState((){
                        active_index = item['index'];
                      }
                      );
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: 10, horizontal: 15),
                      
                      child :
                        Image.asset(
                           item['image'],
                           width: ResponsiveBreakpoints.of(context).isMobile ? 24 :
                           ResponsiveBreakpoints.of(context).isTablet ? 28 : 32,
                           height: ResponsiveBreakpoints.of(context).isMobile ? 24 :
                           ResponsiveBreakpoints.of(context).isTablet ? 28 : 32,
                           color: isActive? Colors.white : Color(0xffFFDAE7),
                      )
                      )
                      );
                  }) .toList()
                      
                  ]
                )
                )
                )
            ),
          ),
          ),
           
          
        ],
      
      ),
    );
  }
}