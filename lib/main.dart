import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/pages/welcome_page.dart';
import 'features/dashboard/presentation/pages/dashboard_page.dart';
import 'core/database/database_helper.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  final session = await DatabaseHelper.instance.getSession();
  final bool shouldAutoLogin = session != null && session['is_remembered'] == 1;

  runApp(SimpariApp(startPage: shouldAutoLogin ? const DashboardPage() : const WelcomePage()));
}

class SimpariApp extends StatelessWidget {
  final Widget startPage;
  const SimpariApp({super.key, required this.startPage});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SIMPARI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: startPage,
    );
  }
}
