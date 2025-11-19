import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:vow_web/Screen/settings/my_profile.dart';
import 'package:vow_web/Screen/settings/team_management.dart';
import 'package:vow_web/Screen/settings/company_settings.dart';
import 'package:vow_web/Screen/login.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _selectedMenu = 'My Profile';

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- LEFT MENU ---
            Container(
              width: isMobile ? 80 : 250,
              decoration: const BoxDecoration(
                border: Border(
                  right: BorderSide(color: Colors.grey, width: 0.5),
                ),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 30),
                  if (!isMobile)
                    const Padding(
                      padding: EdgeInsets.only(left: 20, bottom: 20),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          "Settings",
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),

                  _menuItem("My Profile", Icons.person),
                  _menuItem("Team Management", Icons.group),
                  _menuItem("Company Settings", Icons.business),
                  const Spacer(),
                  _menuItem("Logout", Icons.logout, isLogout: true),
                  const SizedBox(height: 20),
                ],
              ),
            ),

            // --- RIGHT CONTENT ---
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(30),
                child: _buildContent(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    switch (_selectedMenu) {
      case 'My Profile':
        return const MyProfilePage();
      case 'Team Management':
        return const TeamManagementPage();
      case 'Company Settings':
        return const CompanySettingsPage();
      default:
        return const MyProfilePage();
    }
  }

  Widget _menuItem(String title, IconData icon, {bool isLogout = false}) {
    final isSelected = _selectedMenu == title;
    return ListTile(
      leading: Icon(
        icon,
        color: isLogout ? Colors.red : (isSelected ? Colors.pink : Colors.grey),
      ),
      title:
          ResponsiveBreakpoints.of(context).isMobile
              ? null
              : Text(
                title,
                style: TextStyle(
                  color:
                      isLogout
                          ? Colors.red
                          : (isSelected ? Colors.black : Colors.grey),
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
      selected: isSelected,
      selectedTileColor: Colors.pink.withOpacity(0.1),
      onTap: () {
        if (isLogout) {
          Supabase.instance.client.auth.signOut();
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const Login()),
          );
        } else {
          setState(() => _selectedMenu = title);
        }
      },
    );
  }
}
