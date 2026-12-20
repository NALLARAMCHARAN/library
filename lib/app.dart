import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/core.dart';
import 'screens/login/login_screen.dart';
import 'screens/login/splash_screen.dart';
import 'screens/admin/staff_shell.dart';
import 'screens/student/student_shell.dart';

class SmartLibraryApp extends StatelessWidget {
  const SmartLibraryApp({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    Widget home;
    if (!s.ready) {
      home = const SplashScreen();
    } else if (s.user == null) {
      home = const LoginScreen();
    } else if (s.user!.isStudent) {
      home = const StudentShell();
    } else {
      home = const StaffShell();
    }
    return MaterialApp(
      title: AppConst.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: s.themeMode,
      home: home,
    );
  }
}
