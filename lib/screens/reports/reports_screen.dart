import 'package:flutter/material.dart';
import '../../core/core.dart';
import 'report_view_screen.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  static const _icons = {
    ReportType.totalBooks: Icons.library_books,
    ReportType.availableBooks: Icons.check_circle_outline,
    ReportType.issuedBooks: Icons.outbox,
    ReportType.studentBorrowing: Icons.people_alt_outlined,
    ReportType.overdue: Icons.warning_amber_rounded,
    ReportType.fineCollection: Icons.payments_outlined,
    ReportType.monthly: Icons.calendar_month,
    ReportType.mostBorrowed: Icons.trending_up,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        for (final t in ReportType.values)
          AppCard(
            onTap: () => go(context, ReportViewScreen(type: t)),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.softBlue, borderRadius: BorderRadius.circular(12)),
                child: Icon(_icons[t], color: AppColors.navy),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  Text(t.description, style: TextStyle(color: Theme.of(context).hintColor, fontSize: 13)),
                ]),
              ),
              const Icon(Icons.chevron_right),
            ]),
          ),
      ]),
    );
  }
}
