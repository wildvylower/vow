import 'package:flutter/material.dart';
// Update path to include Screen folder
import 'package:vow_web/Screen/login.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

// Import Dashboard untuk pengecekan sesi
import 'package:vow_web/widgets/sidebar.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://hpzufhjbywxnkzcgjpsr.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImhwenVmaGpieXd4bmt6Y2dqcHNyIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjMzMDQxOTcsImV4cCI6MjA3ODg4MDE5N30.NmzK3ve9vdYIF8cg9uIXkGKioHUi4rovOnkOJpuNogU',
  );
  runApp(MyApp());
}

Future<String> getActiveManagerId() async {
  final user = Supabase.instance.client.auth.currentUser;
  if (user == null) return '';

  // 1. Ambil profil user yang sedang login
  final userData =
      await Supabase.instance.client
          .from('profiles')
          .select('id, role, manager_id')
          .eq('id', user.id)
          .single();

  // 2. Cek Role
  if (userData['role'] == 'MANAJEMEN_WO') {
    // Jika dia Manajer, maka ID aktifnya adalah ID dia sendiri
    return user.id;
  } else {
    // Jika dia Tim Internal, ID aktifnya adalah ID bosnya (manager_id)
    // Jika null (error data), kembalikan string kosong
    return userData['manager_id'] ?? '';
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      builder:
          (context, child) => ResponsiveBreakpoints.builder(
            child: child!,
            breakpoints: [
              const Breakpoint(start: 0, end: 450, name: MOBILE),
              const Breakpoint(start: 451, end: 800, name: TABLET),
              const Breakpoint(start: 801, end: 1920, name: DESKTOP),
            ],
          ),
      title: 'Vow App',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        textTheme: GoogleFonts.montserratTextTheme(),
      ),

      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en', 'US'), Locale('id', 'ID')],

      // --- PERBAIKAN: Gunakan AuthGate untuk cek sesi ---
      home: const AuthGate(),
    );
  }
}

// Widget untuk cek sesi login saat app dimulai/refresh
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  // Helper function untuk mengambil role user
  Future<String> _getUserRole(String userId) async {
    try {
      final response =
          await Supabase.instance.client
              .from('profiles')
              .select('role')
              .eq('id', userId)
              .single();

      return response['role'] as String;
    } catch (e) {
      // Jika error (misal internet putus saat ambil role),
      // return role paling aman (CLIENT) agar menu tidak bocor.
      debugPrint("Error fetching role: $e");
      return 'CLIENT';
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        // 1. Loading awal auth state
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final session = snapshot.data?.session;

        // 2. Jika user sudah login (Session ada)
        if (session != null) {
          // --- PERBAIKAN DI SINI ---
          // Kita pakai FutureBuilder lagi untuk ambil 'role' dari tabel profiles
          return FutureBuilder<String>(
            future: _getUserRole(session.user.id),
            builder: (context, roleSnapshot) {
              // Tampilkan loading saat sedang mengambil data Role
              if (roleSnapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 10),
                        Text("Memuat data profil..."),
                      ],
                    ),
                  ),
                );
              }

              // Jika ada error saat ambil role
              if (roleSnapshot.hasError) {
                return const Scaffold(
                  body: Center(child: Text("Gagal memuat role user.")),
                );
              }

              final userRole =
                  roleSnapshot.data ?? 'CLIENT'; // Default fallback

              // Pass role yang didapat ke Sidebar!
              return Sidebar(userRole: userRole);
            },
          );
        }

        // 3. Jika belum login, ke halaman Login
        return const Login();
      },
    );
  }
}
