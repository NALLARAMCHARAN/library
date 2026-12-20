import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/core.dart';
import '../fines/fines_screen.dart';
import '../qr_scanner/scanner_screen.dart';
import '../reports/reports_screen.dart';
import '../settings/librarians_screen.dart';
import '../settings/settings_screen.dart';
import '../transactions/issue_screen.dart';
import '../transactions/return_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.user!;
    Widget tile(IconData i, String t, String sub, Widget page) => AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          onTap: () => go(context, page),
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: AppColors.softBlue, borderRadius: BorderRadius.circular(12)),
              child: Icon(i, color: AppColors.navy),
            ),
            title: Text(t, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(sub),
            trailing: const Icon(Icons.chevron_right),
          ),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        AppCard(
          color: AppColors.navy,
          child: Row(children: [
            const CircleAvatar(radius: 26, backgroundColor: Colors.white24, child: Icon(Icons.person, color: Colors.white, size: 28)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(user.fullName, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
                Text('${user.roleLabel} • @${user.username}', style: const TextStyle(color: Colors.white70)),
              ]),
            ),
          ]),
        ),
        tile(Icons.outbox, 'Issue Book', 'Lend a book to a student', const IssueScreen()),
        tile(Icons.move_to_inbox, 'Return Book', 'Accept a returned book', const ReturnScreen()),
        tile(Icons.qr_code_scanner, 'Scan QR Code', 'Identify a book with the camera', const ScannerScreen()),
        tile(Icons.payments_outlined, 'Fines', 'Pending and collected fines', const FinesScreen()),
        tile(Icons.bar_chart, 'Reports', 'Analytics, PDF and CSV export', const ReportsScreen()),
        if (user.isAdmin) tile(Icons.badge_outlined, 'Librarians', 'Manage librarian accounts', const LibrariansScreen()),
        tile(Icons.settings_outlined, 'Settings', 'Theme, password, backup', const SettingsScreen()),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => doLogout(context, state),
          icon: const Icon(Icons.logout),
          label: const Text('Log out'),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), foregroundColor: AppColors.error),
        ),
      ]),
    );
  }
}
