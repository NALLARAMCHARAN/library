import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/core.dart';
import '../transactions/loan_actions.dart';
import 'student_form_screen.dart';

class _StuData {
  final Student? student;
  final Map<String, num> stats;
  final List<Loan> loans;
  _StuData(this.student, this.stats, this.loans);
}

class StudentDetailScreen extends StatelessWidget {
  final int studentId;
  const StudentDetailScreen({super.key, required this.studentId});

  Future<_StuData> _load() async {
    final s = await StudentRepository().get(studentId);
    if (s == null) return _StuData(null, {}, []);
    final r = LoanRepository();
    return _StuData(s, await r.studentStats(studentId), await r.list(studentId: studentId));
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppState>().user!;
    return DataBuilder<_StuData>(
      load: _load,
      builder: (context, d) {
        final s = d.student;
        if (s == null) {
          return Scaffold(appBar: AppBar(), body: const EmptyState(icon: Icons.person_off_outlined, title: 'Student not found'));
        }
        final current = d.loans.where((l) => !l.isReturned).toList();
        final history = d.loans.where((l) => l.isReturned).toList();
        return Scaffold(
          appBar: AppBar(
            title: const Text('Student Details'),
            actions: [
              if (user.canManage)
                IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => go(context, StudentFormScreen(student: s))),
              if (user.isAdmin)
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: AppColors.error),
                  onPressed: () async {
                    final ok = await confirmDialog(context,
                        title: 'Delete student',
                        message: 'Delete ${s.name} and their borrowing history?',
                        confirmLabel: 'Delete',
                        danger: true);
                    if (!ok || !context.mounted) return;
                    try {
                      await StudentRepository().delete(s.id!);
                      if (!context.mounted) return;
                      context.read<AppState>().dataChanged();
                      Navigator.pop(context);
                      showMsg(context, 'Student deleted');
                    } on AppException catch (e) {
                      showMsg(context, e.message, error: true);
                    }
                  },
                ),
            ],
          ),
          body: ListView(padding: const EdgeInsets.all(16), children: [
            AppCard(
              child: Column(children: [
                Row(children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.softBlue,
                    child: Text(s.name[0].toUpperCase(), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.navy)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(s.name, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                      Text('Adm. No: ${s.admissionNumber}', style: const TextStyle(color: AppColors.teal, fontWeight: FontWeight.w600)),
                    ]),
                  ),
                ]),
                const Divider(height: 28),
                InfoRow('Class / Section', s.classLabel),
                InfoRow('Roll number', s.rollNumber),
                InfoRow('Gender', s.gender),
                InfoRow('Date of birth', fmtDate(s.dob)),
                InfoRow('Father / Guardian', s.fatherName),
                InfoRow('Parent phone', s.parentPhone),
                InfoRow('Address', s.address),
              ]),
            ),
            Row(children: [
              Expanded(child: _Mini('Borrowed', '${d.stats['total']!.toInt()}', AppColors.navy)),
              const SizedBox(width: 8),
              Expanded(child: _Mini('Current', '${d.stats['current']!.toInt()}', AppColors.teal)),
              const SizedBox(width: 8),
              Expanded(child: _Mini('Overdue', '${d.stats['overdue']!.toInt()}', AppColors.warning)),
              const SizedBox(width: 8),
              Expanded(child: _Mini('Fines', fmtMoney(d.stats['fines']!), AppColors.error)),
            ]),
            SectionHeader('Currently borrowed (${current.length})'),
            if (current.isEmpty)
              const AppCard(child: Text('No books currently borrowed.'))
            else
              ...current.map((l) => LoanTile(loan: l, onTap: () => showLoanDetails(context, l))),
            SectionHeader('Borrowing history (${history.length})'),
            if (history.isEmpty)
              const AppCard(child: Text('No returned books yet.'))
            else
              ...history.map((l) => LoanTile(loan: l, onTap: () => showLoanDetails(context, l))),
          ]),
        );
      },
    );
  }
}

class _Mini extends StatelessWidget {
  final String label, value;
  final Color color;
  const _Mini(this.label, this.value, this.color);
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(14)),
        child: Column(children: [
          FittedBox(child: Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color))),
          Text(label, style: TextStyle(fontSize: 11, color: color)),
        ]),
      );
}
