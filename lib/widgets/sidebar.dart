import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vow_web/Screen/dashboard.dart';
import 'package:vow_web/Screen/vendors.dart';
import 'package:vow_web/Screen/activeTask.dart';
import 'package:vow_web/Screen/myProjects.dart';
import 'package:vow_web/Screen/login.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:vow_web/Screen/report.dart';
import 'package:vow_web/Screen/settings/settings_screen.dart';

class Sidebar extends StatefulWidget {
  final String userRole; // Tambahan parameter Role

  const Sidebar({
    super.key,
    this.userRole = 'MANAJEMEN_WO',
  }); // Default ke Manager

  @override
  _SidebarState createState() => _SidebarState();
}

class _SidebarState extends State<Sidebar> {
  int active_index = 0;
  Widget? _customScreen;
  bool menuIsOpen = false; // Untuk screen dinamis seperti Project Details

  final List<Map<String, dynamic>> _allNavItems = [
    {'image': 'images/Home.png', 'title': 'Dashboard', 'index': 0},
    {'image': 'images/project.png', 'title': 'My Projects', 'index': 1},
    {'image': 'images/task.png', 'title': 'Task', 'index': 2},
    {'image': 'images/vendor.png', 'title': 'Vendors', 'index': 3},
    {'image': 'images/report.png', 'title': 'Report', 'index': 4},
    {'image': 'images/Settings.png', 'title': 'Settings', 'index': 5},
  ];

  List<Map<String, dynamic>> get _navItems {
    if (widget.userRole == 'client') {
      // Klien hanya boleh lihat: Dashboard, Project (Miliknya), Task (Tertentu), Vendor (List), Guidebook
      // Kita sembunyikan Report & Settings yang sensitif
      return _allNavItems
          .where(
            (item) => item['title'] != 'Report' && item['title'] != 'Settings',
          )
          .toList();
    }
    return _allNavItems; // Manager lihat semua
  }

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
  // void backToMenu(int index) {
  //   setState(() {
  //     _customScreen = null;
  //     active_index = index;
  //   });
  // }

  // Mendapatkan screen berdasarkan index
  Widget _getScreen() {
    if (_customScreen != null) {
      return _customScreen!;
    }

    switch (active_index) {
      case 0:
        return Dashboard(
          onNavigate: navigateToScreen,
          userRole: widget.userRole,
        );
      case 1:
        return Event(
          onNavigate: navigateToScreen
        );
      case 2:
        return Progress();
      case 3:
        return const VendorsScreen();
      case 4:
        return const ReportPage(); // <--- (Halaman Report)
      case 5:
        return const SettingsScreen(); // <--- (Halaman Settings)
      default:
        return Dashboard(
          onNavigate: navigateToScreen,
          userRole: widget.userRole,
        );
    }
  }

  Future<void> _logout() async {
    await Supabase.instance.client.auth.signOut();
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const Login()),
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
          Padding(
            padding:
                isMobile ? EdgeInsets.zero : const EdgeInsets.only(left: 50),
            child: _getScreen(),
          ),
          if (menuIsOpen)
            AnimatedOpacity(
              duration: const Duration(milliseconds: 300),
              opacity: 0.5,
              child: GestureDetector(
                onTap: () => setState(() => menuIsOpen = false),
                child: Container(color: Colors.black),
              ),
            ),
          GestureDetector(
            onTap: () {
              if (!isMobile) setState(() => menuIsOpen = !menuIsOpen);
            },
            child: AnimatedContainer(
              duration: Durations.medium4,
              curve: Curves.fastOutSlowIn,
              child: SizedBox(
                width:
                    menuIsOpen
                        ? (isMobile ? 200 : 250)
                        : (isMobile ? null : 50),
                child:
                    menuIsOpen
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
      color: const Color(0xffF799BB),
      child: SafeArea(
        child: Container(
          color: const Color(0xffF799BB),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 15),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: isMobile ? 16 : (isTablet ? 16 : 18),
                      backgroundImage: const AssetImage('images/profile.jpg'),
                    ),
                    if (widget.userRole == 'client')
                      const Padding(
                        padding: EdgeInsets.only(left: 8.0),
                        child: Text(
                          "(Client)",
                          style: TextStyle(fontSize: 12, color: Colors.white),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 30),
              ..._navItems.map((item) {
                bool isActive =
                    active_index == item['index'] && _customScreen == null;
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _customScreen = null;
                      active_index = item['index'];
                      if (isMobile) menuIsOpen = false;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 15,
                    ),
                    width: isMobile ? 160 : 200,
                    decoration: BoxDecoration(
                      color:
                          isActive
                              ? const Color(0xffFFAFCC)
                              : Colors.transparent,
                      borderRadius: const BorderRadius.only(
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
                          color:
                              isActive ? Colors.white : const Color(0xffFFDAE7),
                        ),
                        const SizedBox(width: 10),
                        AutoSizeText(
                          item['title'],
                          style: GoogleFonts.montserrat(
                            color:
                                isActive
                                    ? Colors.white
                                    : const Color(0xffFFDAE7),
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
              const Spacer(),
              // Tombol Logout
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.white),
                title: const Text(
                  "Logout",
                  style: TextStyle(color: Colors.white),
                ),
                onTap: _logout,
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // Sidebar dalam keadaan tertutup
  Widget _buildClosedSidebar(bool isMobile, bool isTablet) {
    return SafeArea(
      child:
          isMobile
              ? GestureDetector(
                onTap: () => setState(() => menuIsOpen = !menuIsOpen),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 30),
                  child: FaIcon(FontAwesomeIcons.bars, size: 24),
                ),
              )
              : Container(
                color: const Color(0xffF799BB),
                child: Column(
                  children: [
                    const SizedBox(height: 20),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 15),
                      child: CircleAvatar(
                        radius: isMobile ? 16 : (isTablet ? 16 : 18),
                        backgroundImage: const AssetImage('images/profile.jpg'),
                      ),
                    ),
                    const SizedBox(height: 30),
                    ..._navItems.map((item) {
                      bool isActive =
                          active_index == item['index'] &&
                          _customScreen == null;
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _customScreen = null;
                            active_index = item['index'];
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 10,
                            horizontal: 15,
                          ),
                          child: Image.asset(
                            item['image'],
                            width: isMobile ? 24 : (isTablet ? 28 : 32),
                            height: isMobile ? 24 : (isTablet ? 28 : 32),
                            color:
                                isActive
                                    ? Colors.white
                                    : const Color(0xffFFDAE7),
                          ),
                        ),
                      );
                    }).toList(),
                  ],
                ),
              ),
    );
  }
}
