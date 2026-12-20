import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/core.dart';
import '../books/book_form_screen.dart';
import '../qr_scanner/scanner_screen.dart';
import '../reports/reports_screen.dart';
import '../students/student_form_screen.dart';
import '../transactions/issue_screen.dart';
import '../transactions/return_screen.dart';
import '../transactions/loan_actions.dart';

class _DashData {
  final Map<String, num> stats;
  final List<Map<String, dynamic>> monthly;
  final List<Loan> recent;
  _DashData(this.stats, this.monthly, this.recent);
}

class DashboardScreen extends StatelessWidget {
  final ValueChanged<int> onNavigate;
  const DashboardScreen({super.key, required this.onNavigate});

  Future<_DashData> _load() async {
    final r = LoanRepository();
    return _DashData(await r.dashboardStats(), await r.monthly(), await r.list(limit: 5));
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppState>().user!;
    return Scaffold(
      appBar: AppBar(title: const SchoolTitle()),
      body: DataBuilder<_DashData>(
        load: _load,
        builder: (context, d) {
          final s = d.stats;
          String n(String k) => s[k]!.toInt().toString();
          return ListView(padding: const EdgeInsets.all(16), children: [
            SchoolBanner(welcomeName: user.fullName, roleLabel: user.roleLabel),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.9,
              children: [
                StatCard(icon: Icons.library_books, label: 'Total Books', value: n('totalBooks'), color: AppColors.navy),
                StatCard(icon: Icons.check_circle_outline, label: 'Available', value: n('availableBooks'), color: AppColors.success),
                StatCard(icon: Icons.outbox, label: 'Issued', value: n('issuedBooks'), color: AppColors.teal),
                StatCard(icon: Icons.people_alt_outlined, label: 'Students', value: n('students'), color: const Color(0xFF3F6FD8)),
                StatCard(icon: Icons.badge_outlined, label: 'Librarians', value: n('librarians'), color: const Color(0xFF7B5EA7)),
                StatCard(icon: Icons.swap_horiz, label: 'Active Loans', value: n('activeLoans'), color: AppColors.teal),
                StatCard(icon: Icons.warning_amber_rounded, label: 'Overdue', value: n('overdue'), color: AppColors.warning),
                StatCard(icon: Icons.payments_outlined, label: 'Outstanding Fines', value: fmtMoney(s['fines']!), color: AppColors.error),
              ],
            ),
            const SectionHeader('Quick actions'),
            Wrap(spacing: 10, runSpacing: 10, children: [
              _Quick(Icons.add_box_outlined, 'Add Book', () => go(context, const BookFormScreen())),
              _Quick(Icons.person_add_alt, 'New Admission', () => go(context, const StudentFormScreen())),
              _Quick(Icons.qr_code_scanner, 'Scan QR', () => go(context, const ScannerScreen())),
              _Quick(Icons.outbox, 'Issue Book', () => go(context, const IssueScreen())),
              _Quick(Icons.move_to_inbox, 'Return Book', () => go(context, const ReturnScreen())),
              _Quick(Icons.bar_chart, 'View Reports', () => go(context, const ReportsScreen())),
            ]),
            const SectionHeader('Book availability'),
            AppCard(child: _AvailabilityChart(available: s['availableBooks']!.toInt(), issued: s['issuedBooks']!.toInt())),
            const SectionHeader('Monthly issues & returns'),
            AppCard(child: _MonthlyChart(data: d.monthly)),
            SectionHeader('Recent transactions',
                trailing: TextButton(onPressed: () => onNavigate(3), child: const Text('See all'))),
            if (d.recent.isEmpty)
              const AppCard(child: EmptyState(icon: Icons.receipt_long, title: 'No transactions yet'))
            else
              ...d.recent.map((l) => LoanTile(loan: l, showStudent: true, onTap: () => showLoanDetails(context, l))),
            const SizedBox(height: 12),
          ]);
        },
      ),
    );
  }
}

class _Quick extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _Quick(this.icon, this.label, this.onTap);
  @override
  Widget build(BuildContext context) {
    final w = (MediaQuery.of(context).size.width - 32 - 20) / 3;
    return SizedBox(
      width: w,
      child: AppCard(
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        onTap: onTap,
        child: Column(children: [
          Icon(icon, color: AppColors.teal, size: 28),
          const SizedBox(height: 8),
          Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }
}

class _AvailabilityChart extends StatelessWidget {
  final int available, issued;
  const _AvailabilityChart({required this.available, required this.issued});
  @override
  Widget build(BuildContext context) {
    if (available + issued == 0) {
      return const EmptyState(icon: Icons.pie_chart_outline, title: 'No books yet');
    }
    return Row(children: [
      SizedBox(
        height: 150,
        width: 150,
        child: PieChart(PieChartData(
          sectionsSpace: 3,
          centerSpaceRadius: 34,
          sections: [
            PieChartSectionData(value: available.toDouble(), color: AppColors.success, radius: 30, title: '$available',
                titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            PieChartSectionData(value: issued.toDouble(), color: AppColors.teal, radius: 30, title: issued == 0 ? '' : '$issued',
                titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ],
        )),
      ),
      const SizedBox(width: 20),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _legend(AppColors.success, 'Available', available),
          const SizedBox(height: 10),
          _legend(AppColors.teal, 'Issued', issued),
        ]),
      ),
    ]);
  }

  Widget _legend(Color c, String l, int v) => Row(children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 8),
        Expanded(child: Text(l)),
        Text('$v', style: const TextStyle(fontWeight: FontWeight.w700)),
      ]);
}

class _MonthlyChart extends StatelessWidget {
  final List<Map<String, dynamic>> data;
  const _MonthlyChart({required this.data});
  @override
  Widget build(BuildContext context) {
    final maxV = data.fold<int>(0, (m, e) => [m, e['issued'] as int, e['returned'] as int].reduce((a, b) => a > b ? a : b));
    return Column(children: [
      SizedBox(
        height: 190,
        child: BarChart(BarChartData(
          maxY: (maxV < 3 ? 3 : maxV + 1).toDouble(),
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                interval: 1,
                getTitlesWidget: (v, m) => Text(v.toInt().toString(), style: const TextStyle(fontSize: 10)),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (v, m) {
                  final i = v.toInt();
                  if (i < 0 || i >= data.length) return const SizedBox();
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(data[i]['label'] as String, style: const TextStyle(fontSize: 11)),
                  );
                },
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < data.length; i++)
              BarChartGroupData(x: i, barsSpace: 4, barRods: [
                BarChartRodData(toY: (data[i]['issued'] as int).toDouble(), color: AppColors.navy, width: 9, borderRadius: BorderRadius.circular(3)),
                BarChartRodData(toY: (data[i]['returned'] as int).toDouble(), color: AppColors.teal, width: 9, borderRadius: BorderRadius.circular(3)),
              ]),
          ],
        )),
      ),
      const SizedBox(height: 10),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(width: 10, height: 10, color: AppColors.navy),
        const SizedBox(width: 6),
        const Text('Issued', style: TextStyle(fontSize: 12)),
        const SizedBox(width: 18),
        Container(width: 10, height: 10, color: AppColors.teal),
        const SizedBox(width: 6),
        const Text('Returned', style: TextStyle(fontSize: 12)),
      ]),
    ]);
  }
}
