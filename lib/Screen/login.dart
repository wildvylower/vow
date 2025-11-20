import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vow_web/widgets/sidebar.dart';
// Pastikan import halaman Dashboard Client jika sudah ada, atau kita pakai Sidebar dgn parameter

class Login extends StatefulWidget {
  const Login({super.key});

  @override
  State<Login> createState() => LoginState();
}

class LoginState extends State<Login> {
  late TextEditingController emailController;
  late TextEditingController passwordController;
  bool _isLoading = false; // Untuk loading indicator

  @override
  void initState() {
    super.initState();
    emailController = TextEditingController();
    passwordController = TextEditingController();
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  // --- FUNGSI LOGIN UTAMA ---
  Future<void> _signIn() async {
    // 1. Validasi Input Kosong
    if (emailController.text.isEmpty || passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Harap isi email dan password')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final supabase = Supabase.instance.client;

      // 2. Login ke Supabase Auth
      final AuthResponse res = await supabase.auth.signInWithPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      final User? user = res.user;

      if (user != null) {
        // 3. Ambil Data Role dari Tabel 'profiles'
        // Kita butuh tahu dia Manager atau Client
        final data =
            await supabase
                .from('profiles')
                .select('role')
                .eq('id', user.id)
                .single();

        final String userRole =
            data['role'] ?? 'client'; // Default ke client jika null

        if (mounted) {
          // 4. Arahkan Berdasarkan Role
          if (userRole == 'MANAJEMEN_WO') {
            // Masuk sebagai Admin
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const Sidebar()),
              // Nanti Sidebar bisa kita update biar terima parameter role
            );
          } else {
            // Di dalam fungsi _signIn(), bagian navigasi.
            if (mounted) {
              // Kirim userRole ke Sidebar
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder:
                      (context) =>
                          Sidebar(userRole: userRole), // <--- INI KUNCINYA
                ),
              );
            }

            /// TODO: Kirim parameter role ke Sidebar: Sidebar(userRole: 'client')
          }
        }
      }
    } on AuthException catch (e) {
      // Handle Error Login (Password salah, user tidak ditemukan)
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Login Gagal: ${e.message}')));
      }
    } catch (e) {
      // Handle Error Lainnya
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Terjadi kesalahan: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;

    return Scaffold(
      backgroundColor: const Color(0xffF799BB),
      body: SafeArea(
        child: SizedBox(
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final availableWidth = constraints.maxWidth;
              final scaleFactor =
                  isMobile ? 1.0 : (availableWidth / 1200).clamp(0.75, 1.0);

              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width:
                          isMobile ? availableWidth * 0.9 : 400 * scaleFactor,
                      padding: EdgeInsets.all(20 * scaleFactor),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10 * scaleFactor),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'Hello!',
                            style: TextStyle(
                              fontSize: isMobile ? 24 : 24 * scaleFactor,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Login To Enter!',
                            style: TextStyle(
                              fontSize: isMobile ? 16 : 16 * scaleFactor,
                              color: Colors.black,
                            ),
                          ),
                          const SizedBox(height: 20),

                          // INPUT EMAIL
                          TextFormField(
                            controller: emailController,
                            decoration: InputDecoration(
                              prefixIcon: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                child: FaIcon(
                                  FontAwesomeIcons.envelope,
                                  size: isMobile ? 16 : 16 * scaleFactor,
                                  color: const Color(0xffCBC5CF),
                                ),
                              ),
                              prefixIconConstraints: const BoxConstraints(
                                minWidth: 40,
                                minHeight: 20,
                              ),
                              hintText: 'Email',
                              hintStyle: TextStyle(
                                fontSize: isMobile ? 14 : 14 * scaleFactor,
                                color: const Color(0xffCBC5CF),
                              ),
                              filled: true,
                              fillColor: const Color(0xffEFE8F3),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide.none,
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),

                          SizedBox(height: 20 * scaleFactor),

                          // INPUT PASSWORD
                          TextFormField(
                            controller: passwordController,
                            obscureText: true, // Password harus disembunyikan
                            decoration: InputDecoration(
                              prefixIcon: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                child: FaIcon(
                                  FontAwesomeIcons.key,
                                  size: isMobile ? 16 : 16 * scaleFactor,
                                  color: const Color(0xffCBC5CF),
                                ),
                              ),
                              prefixIconConstraints: const BoxConstraints(
                                minWidth: 40,
                                minHeight: 20,
                              ),
                              hintText: 'Password',
                              hintStyle: TextStyle(
                                fontSize: isMobile ? 14 : 14 * scaleFactor,
                                color: const Color(0xffCBC5CF),
                              ),
                              filled: true,
                              fillColor: const Color(0xffEFE8F3),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide.none,
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            textInputAction:
                                TextInputAction
                                    .done, // Ubah tombol keyboard jadi 'Done'
                            onFieldSubmitted: (value) {
                              _signIn(); // Panggil fungsi login Anda saat Enter ditekan
                            },
                          ),
                          SizedBox(height: 30 * scaleFactor),

                          // TOMBOL LOGIN
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed:
                                  _isLoading
                                      ? null
                                      : _signIn, // Disable jika loading
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xffF799BB),
                                padding: EdgeInsets.symmetric(
                                  vertical: 15 * scaleFactor,
                                  horizontal: 50 * scaleFactor,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    20 * scaleFactor,
                                  ),
                                ),
                              ),
                              child:
                                  _isLoading
                                      ? SizedBox(
                                        height: 20 * scaleFactor,
                                        width: 20 * scaleFactor,
                                        child: const CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      )
                                      : Text(
                                        'Login',
                                        style: TextStyle(
                                          fontSize:
                                              isMobile ? 16 : 16 * scaleFactor,
                                          color: Colors.white,
                                        ),
                                      ),
                            ),
                          ),

                          const SizedBox(height: 20),

                          Text(
                            'Forgot Password?',
                            style: TextStyle(
                              fontSize: isMobile ? 12 : 12 * scaleFactor,
                              color: Colors.black,
                            ),
                          ),

                          const SizedBox(height: 30),

                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 20),
                            child: Divider(color: Colors.grey, thickness: 1),
                          ),

                          const SizedBox(height: 30),
                          Text(
                            'Request manager account',
                            style: TextStyle(
                              fontSize: isMobile ? 14 : 14 * scaleFactor,
                              color: Colors.black,
                            ),
                          ),

                          const SizedBox(height: 10),

                          // TOMBOL REQUEST ACCOUNT (FIXED)
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: () {
                                // Tampilkan Dialog Informasi karena Create Manual
                                showDialog(
                                  context: context,
                                  builder:
                                      (ctx) => AlertDialog(
                                        title: const Text("Hubungi Admin"),
                                        content: const Text(
                                          "Untuk keamanan, akun Manager hanya bisa dibuat oleh Administrator sistem. Silakan hubungi IT Support.",
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(ctx),
                                            child: const Text("OK"),
                                          ),
                                        ],
                                      ),
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xffF799BB),
                                padding: EdgeInsets.symmetric(
                                  vertical: 15 * scaleFactor,
                                  horizontal: 50 * scaleFactor,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    20 * scaleFactor,
                                  ),
                                ),
                              ),
                              child: Text(
                                'Request Account',
                                style: TextStyle(
                                  fontSize: isMobile ? 16 : 16 * scaleFactor,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
