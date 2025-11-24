import 'package:flutter/material.dart';
// Update path to include Screen folder
import 'package:vow_web/Screen/login.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
      title: 'Flutter Demo',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        textTheme: GoogleFonts.montserratTextTheme(),
      ),

      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        FlutterQuillLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en', 'US'), Locale('id', 'ID')],

      home: Login(),
    );
  }
}
