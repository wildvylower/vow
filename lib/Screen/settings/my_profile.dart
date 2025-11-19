import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MyProfilePage extends StatefulWidget {
  const MyProfilePage({super.key});

  @override
  State<MyProfilePage> createState() => _MyProfilePageState();
}

class _MyProfilePageState extends State<MyProfilePage> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    setState(() => _emailController.text = user.email ?? '');

    // Ambil Nama dari tabel profiles
    final data =
        await Supabase.instance.client
            .from('profiles')
            .select()
            .eq('id', user.id)
            .single();
    if (mounted) {
      setState(() => _nameController.text = data['full_name'] ?? '');
    }
  }

  Future<void> _updateProfile() async {
    setState(() => isLoading = true);
    try {
      final user = Supabase.instance.client.auth.currentUser;

      // 1. Update Nama
      await Supabase.instance.client
          .from('profiles')
          .update({'full_name': _nameController.text})
          .eq('id', user!.id);

      // 2. Update Password (Jika diisi)
      if (_passwordController.text.isNotEmpty) {
        await Supabase.instance.client.auth.updateUser(
          UserAttributes(password: _passwordController.text),
        );
      }

      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Profile Updated!")));
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "My Profile",
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 30),

        const Text("Name"),
        TextField(controller: _nameController),
        const SizedBox(height: 20),

        const Text("Email (Read Only)"),
        TextField(
          controller: _emailController,
          readOnly: true,
          decoration: const InputDecoration(filled: true),
        ),
        const SizedBox(height: 20),

        const Text("New Password (Leave empty to keep current)"),
        TextField(controller: _passwordController, obscureText: true),
        const SizedBox(height: 40),

        ElevatedButton(
          onPressed: isLoading ? null : _updateProfile,
          child:
              isLoading
                  ? const CircularProgressIndicator()
                  : const Text("SAVE CHANGES"),
        ),
      ],
    );
  }
}
