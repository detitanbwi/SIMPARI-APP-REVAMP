import 'package:flutter/material.dart';
import 'package:simpari_revamp/core/theme/app_colors.dart';
import 'package:simpari_revamp/features/public/presentation/pages/tax_check_page.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              // Logo Placeholder
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Image.asset('assets/images/logo-simpari.png', height: 50), 
                  const SizedBox(width: 6), 
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SIMPARI',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                      Transform.translate(
                        offset: const Offset(0, -4),
                        child: Text(
                          'SISTEM PEMUNGUTAN PAJAK PBB',
                          style: TextStyle(
                            fontSize: 10,
                            color: AppColors.neutral,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 48),
              // Illustration
              Image.asset('assets/images/ilustrasi1.png', height: 200),
              const SizedBox(height: 48),
              const Text(
                'Selamat datang di SIMPARI',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Sistem Pemungutan Pajak PBB yang modern dan efisien.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: AppColors.neutral),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const TaxCheckPage()),
                  );
                },
                child: const Text('Ayo Mulai!', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 24),
              const Text(
                '© 2024 SIMPARI. Hak Cipta Dilindungi.',
                style: TextStyle(fontSize: 12, color: AppColors.neutral),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
