import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:simpari_revamp/core/theme/app_colors.dart';
import 'package:simpari_revamp/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:simpari_revamp/core/api/auth_service.dart';
import 'package:simpari_revamp/core/database/database_helper.dart';
import 'package:simpari_revamp/features/public/presentation/pages/tax_check_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  bool _obscureText = true;
  bool _rememberMe = false;
  final _nikController = TextEditingController();
  final _passwordController = TextEditingController();

  final _authService = AuthService();

  void _showLoadingDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 50,
                height: 50,
                child: CircularProgressIndicator(
                  strokeWidth: 4,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Memverifikasi Data',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Mohon tunggu, sedang menghubungkan ke server...',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.neutral, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleLogin() async {
    if (_nikController.text.isEmpty || _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('NIK dan Kata Sandi tidak boleh kosong')),
      );
      return;
    }

    // Hide keyboard
    FocusScope.of(context).unfocus();

    // Show loading
    _showLoadingDialog();

    // Call API
    final response = await _authService.login(
      _nikController.text,
      _passwordController.text,
    );

    // Dismiss loading
    if (mounted) Navigator.pop(context);

    if (response['success'] == true) {
      // Save Session
      await DatabaseHelper.instance.saveSession({
        'nik': response['user']['nik'],
        'nama_petugas': response['user']['role'], // Or another field if available
        'token': response['token'],
        'last_login': DateTime.now().toIso8601String(),
        'is_remembered': _rememberMe ? 1 : 0,
      });

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const DashboardPage()),
        );
      }
    } else {
      // Show Error Alert
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Login Gagal'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(response['message'] ?? 'NIK atau password salah'),
                  if (response['raw_response'] != null) ...[
                    const SizedBox(height: 12),
                    const Text('Raw Response:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    Text(response['raw_response'], style: const TextStyle(fontSize: 10, color: Colors.red)),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: BackButton(color: AppColors.primary),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          children: [
            const SizedBox(height: 20),
            Image.asset('assets/images/ilustrasi2.png', height: 180),
            const SizedBox(height: 24),
            const Text(
              'Masuk SIMPARI',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
            const Text(
              'Sistem Pemungutan Pajak',
              style: TextStyle(color: AppColors.neutral),
            ),
            const SizedBox(height: 40),
            TextField(
              controller: _nikController,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.person_outline),
                hintText: 'NIK',
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _passwordController,
              obscureText: _obscureText,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.lock_outline),
                hintText: 'Kata Sandi',
                suffixIcon: IconButton(
                  icon: Icon(_obscureText ? Icons.visibility_off : Icons.visibility),
                  onPressed: () => setState(() => _obscureText = !_obscureText),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Checkbox(
                  value: _rememberMe,
                  onChanged: (val) => setState(() => _rememberMe = val!),
                  activeColor: AppColors.primary,
                ),
                const Text('Ingat saya', style: TextStyle(color: AppColors.primary)),
                const Spacer(),
              ],
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _handleLogin,
              child: const Text('Masuk'),
            ),
            const SizedBox(height: 24),
            TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const TaxCheckPage()),
                );
              },
              child: RichText(
                text: const TextSpan(
                  style: TextStyle(color: AppColors.neutral, fontSize: 14),
                  children: [
                    TextSpan(text: 'Anda bukan petugas pemungut? '),
                    TextSpan(
                      text: 'Klik disini',
                      style: TextStyle(color: AppColors.secondary, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {},
              child: const Text(
                'Lupa kata sandi?',
                style: TextStyle(color: AppColors.secondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
