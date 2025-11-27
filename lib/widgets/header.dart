import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class Header extends StatefulWidget {
  final GlobalKey<ScaffoldState> scaffoldKey;

  const Header({super.key, required this.scaffoldKey});

  @override
  State<Header> createState() => _HeaderState();
}

class _HeaderState extends State<Header> {
  final supabase = Supabase.instance.client;

  String userName = "Loading...";
  String userRole = "";
  String? avatarUrl;

  @override
  void initState() {
    super.initState();
    _fetchUserProfile();
  }

  Future<void> _fetchUserProfile() async {
    try {
      final user = supabase.auth.currentUser;
      if (user != null) {
        // Ambil data profil user yang sedang login
        final data =
            await supabase
                .from('profiles')
                .select('full_name, role, avatar_url')
                .eq('id', user.id)
                .single();

        if (mounted) {
          setState(() {
            userName = data['full_name'] ?? 'User';
            userRole = (data['role'] ?? '').toString().replaceAll('_', ' ');
            avatarUrl = data['avatar_url'];
          });
        }
      }
    } catch (e) {
      debugPrint("Error fetching header profile: $e");
      if (mounted) setState(() => userName = "Guest");
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      color: Colors.white,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // KIRI: Hamburger Menu (Mobile Only) atau Judul Dashboard
          Row(
            children: [
              if (isMobile)
                IconButton(
                  icon: const Icon(Icons.menu, color: Color(0xffE673B2)),
                  onPressed:
                      () => widget.scaffoldKey.currentState?.openDrawer(),
                ),
            ],
          ),

          // KANAN: Notifikasi & Profil
          Row(
            children: [
              // Icon Lonceng (Dummy Action)
              IconButton(
                icon: const Icon(
                  Icons.notifications_none_rounded,
                  color: Colors.grey,
                ),
                onPressed: () {},
              ),
              const SizedBox(width: 15),

              // Profil Area
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xffF4F7FE),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Row(
                  children: [
                    // Avatar Image
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: const Color(0xffE673B2),
                      backgroundImage:
                          (avatarUrl != null && avatarUrl!.isNotEmpty)
                              ? NetworkImage(avatarUrl!)
                              : null,
                      child:
                          (avatarUrl == null || avatarUrl!.isEmpty)
                              ? Text(
                                userName.isNotEmpty
                                    ? userName[0].toUpperCase()
                                    : 'U',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              )
                              : null,
                    ),

                    // Nama & Role (Hanya tampil di Desktop/Tablet)
                    if (!isMobile) ...[
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            userName,
                            style: GoogleFonts.montserrat(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xff2B3674),
                            ),
                          ),
                          Text(
                            userRole,
                            style: GoogleFonts.montserrat(
                              fontSize: 10,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 5),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
