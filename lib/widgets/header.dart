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

  // --- LOGIKA BARU: CENTRALIZED AVATAR (COMPANY LOGO) ---
  Future<void> _fetchUserProfile() async {
    try {
      final user = supabase.auth.currentUser;
      if (user != null) {
        // 1. Ambil info dasar user yang login
        final userData =
            await supabase
                .from('profiles')
                .select('full_name, role, manager_id')
                .eq('id', user.id)
                .maybeSingle();

        if (userData != null) {
          String name = userData['full_name'] ?? 'User';
          String roleRaw = (userData['role'] ?? '').toString();
          String roleDisplay = roleRaw.replaceAll('_', ' ');
          String? targetManagerId;

          // 2. Tentukan Siapa Manajernya (Sumber Foto)
          if (roleRaw == 'client') {
            // Jika Client: Cari owner_id dari project dia
            final projectData =
                await supabase
                    .from('projects')
                    .select('owner_id')
                    .eq('linked_client_id', user.id)
                    .maybeSingle();
            targetManagerId = projectData?['owner_id'];
          } else if (roleRaw == 'MANAJEMEN_WO') {
            // Jika Manager: Pakai ID sendiri
            targetManagerId = user.id;
          } else {
            // Jika Tim Internal: Pakai manager_id dari profilnya
            targetManagerId = userData['manager_id'];
          }

          // 3. Ambil Foto Profil milik Manager (Perusahaan)
          String? companyAvatar;
          if (targetManagerId != null) {
            final managerData =
                await supabase
                    .from('profiles')
                    .select('avatar_url')
                    .eq('id', targetManagerId)
                    .maybeSingle();
            companyAvatar = managerData?['avatar_url'];
          }

          if (mounted) {
            setState(() {
              userName = name; // Nama tetap nama user asli
              userRole = roleDisplay; // Role tetap role asli
              avatarUrl = companyAvatar; // Foto pakai foto Manager/Perusahaan
            });
          }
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
          // KIRI: Hamburger Menu (Mobile Only)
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
                    // Avatar Image (Sekarang menampilkan Foto Manager/Perusahaan)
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
                            userName, // Nama User Asli
                            style: GoogleFonts.montserrat(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xff2B3674),
                            ),
                          ),
                          Text(
                            userRole.toUpperCase(), // Role User Asli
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
