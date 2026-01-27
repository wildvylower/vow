import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vow_web/widgets/sidebar.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/services.dart';

class Login extends StatefulWidget {
  const Login({super.key});

  @override
  State<Login> createState() => LoginState();
}

class LoginState extends State<Login> {
  late TextEditingController emailController;
  late TextEditingController passwordController;
  bool _isLoading = false;
  bool _isPasswordVisible = false;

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

  // --- FUNGSI LOGIN UTAMA (TIDAK BERUBAH) ---
  Future<void> _signIn() async {
    if (emailController.text.isEmpty || passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Harap isi email dan password')),
      );
      return;
    }

    TextInput.finishAutofillContext();

    setState(() => _isLoading = true);

    try {
      final supabase = Supabase.instance.client;

      final AuthResponse res = await supabase.auth.signInWithPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      final User? user = res.user;

      if (user != null) {
        final data =
            await supabase
                .from('profiles')
                .select('role')
                .eq('id', user.id)
                .maybeSingle();

        final String userRole = data?['role'] ?? 'client';

        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => Sidebar(userRole: userRole),
            ),
          );
        }
      }
    } on AuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Login Gagal: ${e.message}')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Terjadi kesalahan: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- REVISI: PESAN WHATSAPP LEBIH SPESIFIK ---
  Future<void> _launchWhatsApp() async {
    const String phoneNumber = '6281227670029';
    // Diubah agar format pesannya jelas untuk pendaftaran Manajer WO baru
    const String message =
        'Halo! Saya ingin mendaftarkan Wedding Organizer saya untuk menjadi mitra Vow.\n\nNama Bisnis: \nNama Manager: \nDetail Bisnis: \nEmail: ';
    final Uri url = Uri.parse(
      'https://wa.me/$phoneNumber?text=${Uri.encodeComponent(message)}',
    );

    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not launch $url');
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
                            'Welcome Back!', // Sedikit diubah agar lebih ramah
                            style: TextStyle(
                              fontSize: isMobile ? 24 : 24 * scaleFactor,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Please login to access your dashboard.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: isMobile ? 16 : 16 * scaleFactor,
                              color: Colors.black,
                            ),
                          ),
                          const SizedBox(height: 20),

                          // --- FORM LOGIN (TIDAK BERUBAH) ---
                          AutofillGroup(
                            child: Column(
                              children: [
                                TextFormField(
                                  controller: emailController,
                                  keyboardType: TextInputType.emailAddress,
                                  autofillHints: const [AutofillHints.email],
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
                                      fontSize:
                                          isMobile ? 14 : 14 * scaleFactor,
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

                                TextFormField(
                                  controller: passwordController,
                                  obscureText: !_isPasswordVisible,
                                  autofillHints: const [AutofillHints.password],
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
                                    suffixIcon: IconButton(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                      constraints: const BoxConstraints(
                                        minWidth: 40,
                                      ),
                                      icon: FaIcon(
                                        _isPasswordVisible
                                            ? FontAwesomeIcons.eye
                                            : FontAwesomeIcons.eyeSlash,
                                        size: isMobile ? 16 : 16 * scaleFactor,
                                        color: const Color(0xffCBC5CF),
                                      ),
                                      onPressed: () {
                                        setState(() {
                                          _isPasswordVisible =
                                              !_isPasswordVisible;
                                        });
                                      },
                                    ),
                                    hintText: 'Password',
                                    hintStyle: TextStyle(
                                      fontSize:
                                          isMobile ? 14 : 14 * scaleFactor,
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
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (value) {
                                    _signIn();
                                  },
                                ),
                              ],
                            ),
                          ),

                          SizedBox(height: 30 * scaleFactor),

                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _signIn,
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

                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 20),
                            child: Divider(color: Colors.grey, thickness: 1),
                          ),

                          const SizedBox(height: 20),
                          Text(
                            'Are you a Wedding Organizer Manager?',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: isMobile ? 14 : 14 * scaleFactor,
                              color: Colors.black,
                              fontWeight: FontWeight.w500,
                            ),
                          ),

                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: () {
                                _launchWhatsApp();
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
                                'Try Vow on your Business!',
                                style: TextStyle(
                                  fontSize: isMobile ? 16 : 16 * scaleFactor,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '(Staff & Clients: Contact your Manager for access)',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: isMobile ? 10 : 10 * scaleFactor,
                              color: Colors.grey,
                              fontStyle: FontStyle.italic,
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
