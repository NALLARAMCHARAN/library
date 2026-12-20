import 'package:flutter/material.dart';
import '../../core/core.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.navy,
      body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), shape: BoxShape.circle),
            child: const Icon(Icons.account_balance_rounded, size: 60, color: Colors.white),
          ),
          const SizedBox(height: 22),
          const Text(AppConst.appName,
              style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          const SizedBox(height: 2),
          const Text('${AppConst.schoolFullName}, ${AppConst.schoolPlace}',
              style: TextStyle(color: Colors.white70, fontSize: 14)),
          const SizedBox(height: 4),
          const Text(AppConst.tagline, style: TextStyle(color: Colors.white54, fontSize: 12)),
          const SizedBox(height: 36),
          const SizedBox(
              width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 3, color: AppColors.teal)),
        ]),
      ),
    );
  }
}
