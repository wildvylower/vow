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

import 'package:vow_web/Screen/settings/my_profile.dart';
import 'package:vow_web/Screen/settings/team_management.dart';
import 'package:vow_web/Screen/settings/company_settings.dart';

class Sidebar extends StatefulWidget {
  final String userRole;

  const Sidebar({super.key, this.userRole = 'MANAJEMEN_WO'});

  @override
  _SidebarState createState() => _SidebarState();
}

class _SidebarState extends State<Sidebar> {
  int active_index = 0;
  Widget? _customScreen;
  bool menuIsOpen = false;
  bool _isSettingsExpanded = false; // State untuk dropdown

  final List<Map<String, dynamic>> _allNavItems = [
    {'image': 'images/Home.png', 'title': 'Dashboard', 'index': 0},
    {'image': 'images/project.png', 'title': 'My Projects', 'index': 1},
    {'image': 'images/task.png', 'title': 'Task', 'index': 2},
    {'image': 'images/vendor.png', 'title': 'Vendors', 'index': 3},
    {'image': 'images/report.png', 'title': 'Report', 'index': 4},
    {
      'image': 'images/Settings.png',
      'title': 'Settings',
      'index': -1, // Placeholder index
      'children': [
        {'title': 'My Profile', 'index': 5, 'icon': Icons.person},
        {'title': 'Team Management', 'index': 6, 'icon': Icons.group},
        {'title': 'Company Settings', 'index': 7, 'icon': Icons.business},
      ],
    },
  ];

  List<Map<String, dynamic>> get _navItems {
    // 1. ROLE CLIENT
    if (widget.userRole == 'CLIENT') {
      return _allNavItems
          .where(
            (item) =>
                item['title'] != 'Report' &&
                item['title'] != 'Settings' &&
                item['title'] != 'Vendors' &&
                item['title'] != 'My Projects',
          )
          .toList();
    }
    // 2. ROLE TIM INTERNAL WO
    else if (widget.userRole == 'TIM_INTERNAL_WO') {
      return _allNavItems
          .where(
            (item) => item['title'] != 'Report' && item['title'] != 'Settings',
          )
          .toList();
    }

    // 3. ROLE MANAGER (Default)
    return _allNavItems;
  }

  // Fungsi callback untuk navigasi
  void navigateToScreen(Widget screen, {int? menuIndex}) {
    setState(() {
      _customScreen = screen;
      if (menuIndex != null) {
        active_index = menuIndex;
      }
    });
  }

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
        return Event(onNavigate: navigateToScreen);
      case 2:
        return Progress();
      case 3:
        return const VendorsScreen();
      case 4:
        return const ReportPage();
      // --- ROUTING SETTINGS ---
      case 5:
        return const MyProfilePage();
      case 6:
        return const TeamManagement();
      case 7:
        return const CompanySettings();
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

  // --- BAGIAN INI YANG DIBENARKAN LOGIKANYA ---
  // Ganti method _buildOpenSidebar dengan ini:
  Widget _buildOpenSidebar(bool isMobile, bool isTablet) {
    return ColoredBox(
      color: const Color(0xffF799BB),
      child: SafeArea(
        child: Container(
          color: const Color(0xffF799BB),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start, // PENTING: Agar item menempel ke kiri
            children: [
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 15),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: isMobile ? 16 : (isTablet ? 16 : 18),
                      backgroundImage: const AssetImage('images/app_logo.png'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),

              // GANTI ListView DENGAN SingleChildScrollView + Column
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment
                            .start, // PENTING: Agar lebar container dipatuhi
                    children:
                        _navItems.map((item) {
                          bool hasChildren = item.containsKey('children');
                          bool isActive =
                              hasChildren
                                  ? (item['children'] as List).any(
                                    (child) => child['index'] == active_index,
                                  )
                                  : (active_index == item['index'] &&
                                      _customScreen == null);

                          if (hasChildren) {
                            return Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment
                                      .start, // Pastikan sub-column juga rata kiri
                              children: [
                                // 1. TOMBOL INDUK (SETTINGS)
                                GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      _isSettingsExpanded =
                                          !_isSettingsExpanded;
                                    });
                                  },
                                  child: _buildMenuItem(
                                    isMobile: isMobile,
                                    isTablet: isTablet,
                                    isActive: isActive,
                                    imagePath: item['image'],
                                    title: item['title'],
                                    suffix: Icon(
                                      _isSettingsExpanded
                                          ? Icons.keyboard_arrow_up
                                          : Icons.keyboard_arrow_down,
                                      color:
                                          isActive
                                              ? Colors.white
                                              : const Color(0xffFFDAE7),
                                      size: 16,
                                    ),
                                  ),
                                ),

                                // 2. ANAK-ANAK MENU
                                if (_isSettingsExpanded)
                                  ...(item['children'] as List).map((child) {
                                    bool isChildActive =
                                        active_index == child['index'] &&
                                        _customScreen == null;
                                    return GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          _customScreen = null;
                                          active_index = child['index'];
                                          if (isMobile) menuIsOpen = false;
                                        });
                                      },
                                      child: Container(
                                        // Lebar container child manual
                                        width: isMobile ? 160 : 200,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 8,
                                          horizontal: 15,
                                        ),
                                        decoration: BoxDecoration(
                                          color:
                                              isChildActive
                                                  ? const Color(0xffE68BAC)
                                                  : Colors.transparent,
                                          borderRadius: const BorderRadius.only(
                                            topRight: Radius.circular(10),
                                            bottomRight: Radius.circular(10),
                                          ),
                                        ),
                                        child: Container(
                                          margin: EdgeInsets.only(left: 20),
                                          child: Row(
                                            children: [
                                              Icon(
                                                child['icon'],
                                                size: isMobile ? 18 : 20,
                                                color:
                                                    isChildActive
                                                        ? Colors.white
                                                        : const Color(
                                                          0xffFFDAE7,
                                                        ),
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: AutoSizeText(
                                                  child['title'],
                                                  maxLines: 1,
                                                  style: GoogleFonts.montserrat(
                                                    color:
                                                        isChildActive
                                                            ? Colors.white
                                                            : const Color(
                                                              0xffFFDAE7,
                                                            ),
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                              ],
                            );
                          } else {
                            // MENU BIASA
                            return GestureDetector(
                              onTap: () {
                                setState(() {
                                  _customScreen = null;
                                  active_index = item['index'];
                                  if (isMobile) menuIsOpen = false;
                                  _isSettingsExpanded = false;
                                });
                              },
                              child: _buildMenuItem(
                                isMobile: isMobile,
                                isTablet: isTablet,
                                isActive: isActive,
                                imagePath: item['image'],
                                title: item['title'],
                              ),
                            );
                          }
                        }).toList(),
                  ),
                ),
              ),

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

  // Helper Widget agar UI konsisten dan kode lebih rapi
  Widget _buildMenuItem({
    required bool isMobile,
    required bool isTablet,
    required bool isActive,
    required String imagePath,
    required String title,
    Widget? suffix,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 15),
      width: isMobile ? 160 : 200,
      decoration: BoxDecoration(
        color: isActive ? const Color(0xffFFAFCC) : Colors.transparent,
        borderRadius: const BorderRadius.only(
          topRight: Radius.circular(10),
          bottomRight: Radius.circular(10),
        ),
      ),
      child: Row(
        mainAxisAlignment:
            MainAxisAlignment.spaceBetween, // Agar suffix (panah) di kanan
        children: [
          Expanded(
            child: Row(
              children: [
                Image.asset(
                  imagePath,
                  width: isMobile ? 24 : (isTablet ? 28 : 32),
                  height: isMobile ? 24 : (isTablet ? 28 : 32),
                  color: isActive ? Colors.white : const Color(0xffFFDAE7),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AutoSizeText(
                    title,
                    maxLines: 1,
                    style: GoogleFonts.montserrat(
                      color: isActive ? Colors.white : const Color(0xffFFDAE7),
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (suffix != null) suffix,
        ],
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
                      bool hasChildren = item.containsKey('children');
                      // Cek jika salah satu anak aktif, maka parent (Settings) terlihat aktif
                      bool isActive =
                          hasChildren
                              ? (item['children'] as List).any(
                                (child) => child['index'] == active_index,
                              )
                              : (active_index == item['index'] &&
                                  _customScreen == null);

                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            // Jika sidebar tertutup diklik: Buka sidebar
                            menuIsOpen = true;
                            if (hasChildren) {
                              // Jika settings, otomatis expand dropdownnya
                              _isSettingsExpanded = true;
                            } else {
                              _customScreen = null;
                              active_index = item['index'];
                            }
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
