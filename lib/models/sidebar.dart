import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:vow_web/Screen/dashboard.dart';
import 'package:vow_web/Screen/vendors.dart';
import 'package:vow_web/Screen/activeTask.dart';
import 'package:vow_web/Screen/guidebook.dart';
import 'package:vow_web/Screen/myProjects.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:google_fonts/google_fonts.dart';

class Sidebar extends StatefulWidget {
  const Sidebar({super.key});

  @override
  _SidebarState createState() => _SidebarState();
}

class _SidebarState extends State<Sidebar> {
  int active_index = 0;
  Widget? _customScreen; // Untuk screen dinamis seperti Project Details
  
  final List<Map<String, dynamic>> _navItems = [
    {'image': 'images/Home.png', 'title': 'Dashboard', 'index': 0},
    {'image': 'images/project.png', 'title': 'My Projects', 'index': 1},
    {'image': 'images/task.png', 'title': 'Task', 'index': 2},
    {'image': 'images/vendor.png', 'title': 'Vendors', 'index': 3},
    {'image': 'images/report.png', 'title': 'Report', 'index': 4},
    {'image': 'images/Settings.png', 'title': 'Settings', 'index': 5},
  ];
  
  bool menuIsOpen = false;

  // Fungsi callback untuk navigasi dari child screen
  void navigateToScreen(Widget screen, {int? menuIndex}) {
    setState(() {
      _customScreen = screen;
      if (menuIndex != null) {
        active_index = menuIndex;
      }
    });
  }

  // Fungsi untuk kembali ke menu normal
  void backToMenu(int index) {
    setState(() {
      _customScreen = null;
      active_index = index;
    });
  }

  // Mendapatkan screen berdasarkan index
  Widget _getScreen() {
    // Jika ada custom screen (seperti Project Details), tampilkan itu
    if (_customScreen != null) {
      return _customScreen!;
    }
    
    // Jika tidak, tampilkan screen normal
    switch (active_index) {
      case 0:
        return Dashboard(
          onNavigate: navigateToScreen,
        );
      case 1:
        return Event();
      case 2:
        return Progress();
      case 3:
        return Vendors();
      case 4:
        return Guidebook();
      case 5:
        return Dashboard(
          onNavigate: navigateToScreen,
        ); // Ganti dengan Settings page
      default:
        return Dashboard(
          onNavigate: navigateToScreen,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final isTablet = ResponsiveBreakpoints.of(context).isTablet;
    
    return Scaffold(
      body: Stack(
        children: [
          // Content area
          Padding(
            padding: isMobile
                ? EdgeInsets.zero
                : EdgeInsets.only(left: 50),
            child: _getScreen(),
          ),
          
          // Dark overlay when sidebar is open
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
          
          // Sidebar
          GestureDetector(
            onTap: () {
              if (!isMobile) {
                setState(() {
                  menuIsOpen = !menuIsOpen;
                });
              }
            },
            child: AnimatedContainer(
              duration: Durations.medium4,
              curve: Curves.fastOutSlowIn,
              child: SizedBox(
                width: menuIsOpen
                    ? (isMobile ? 200 : 250)
                    : (isMobile ? null : 50),
                child: menuIsOpen
                    ? _buildOpenSidebar(isMobile, isTablet)
                    : _buildClosedSidebar(isMobile, isTablet),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Sidebar dalam keadaan terbuka
  Widget _buildOpenSidebar(bool isMobile, bool isTablet) {
    return ColoredBox(
      color: Color(0xffF799BB),
      child: SafeArea(
        child: Container(
          color: Color(0xffF799BB),
          child: SizedBox(
            height: double.infinity,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 15),
                    child: CircleAvatar(
                      radius: isMobile ? 16 : (isTablet ? 16 : 18),
                      backgroundImage: AssetImage('images/profile.jpg'),
                    ),
                  ),
                  SizedBox(height: 30),
                  ..._navItems.map((item) {
                    bool isActive = active_index == item['index'] && _customScreen == null;
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _customScreen = null; // Clear custom screen
                          active_index = item['index'];
                          if (isMobile) {
                            menuIsOpen = false;
                          }
                        });
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          vertical: 10,
                          horizontal: 15,
                        ),
                        width: isMobile ? 160 : 200,
                        decoration: BoxDecoration(
                          color: isActive
                              ? Color(0xffFFAFCC)
                              : Colors.transparent,
                          borderRadius: BorderRadius.only(
                            topRight: Radius.circular(10),
                            bottomRight: Radius.circular(10),
                          ),
                        ),
                        child: Row(
                          children: [
                            Image.asset(
                              item['image'],
                              width: isMobile ? 24 : (isTablet ? 28 : 32),
                              height: isMobile ? 24 : (isTablet ? 28 : 32),
                              color: isActive
                                  ? Colors.white
                                  : Color(0xffFFDAE7),
                            ),
                            SizedBox(width: 10),
                            AutoSizeText(
                              item['title'],
                              style: GoogleFonts.montserrat(
                                color: isActive
                                    ? Colors.white
                                    : Color(0xffFFDAE7),
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              minFontSize: 10,
                              maxFontSize: 18,
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Sidebar dalam keadaan tertutup
  Widget _buildClosedSidebar(bool isMobile, bool isTablet) {
    return SafeArea(
      child: isMobile
          ? GestureDetector(
              onTap: () {
                setState(() {
                  menuIsOpen = !menuIsOpen;
                });
              },
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 30),
                child: FaIcon(FontAwesomeIcons.bars, size: 24),
              ),
            )
          : Container(
              color: Color(0xffF799BB),
              child: SizedBox.expand(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      SizedBox(height: 20),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 15),
                        child: CircleAvatar(
                          radius: isMobile ? 16 : (isTablet ? 16 : 18),
                          backgroundImage: AssetImage('images/profile.jpg'),
                        ),
                      ),
                      SizedBox(height: 30),
                      ..._navItems.map((item) {
                        bool isActive = active_index == item['index'] && _customScreen == null;
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _customScreen = null; // Clear custom screen
                              active_index = item['index'];
                            });
                          },
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              vertical: 10,
                              horizontal: 15,
                            ),
                            child: Image.asset(
                              item['image'],
                              width: isMobile ? 24 : (isTablet ? 28 : 32),
                              height: isMobile ? 24 : (isTablet ? 28 : 32),
                              color: isActive
                                  ? Colors.white
                                  : Color(0xffFFDAE7),
                            ),
                          ),
                        );
                      }).toList(),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}