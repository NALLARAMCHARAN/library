import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/core.dart';

class FinesScreen extends StatelessWidget {
  final int? studentId;
  final bool embedded;
  const FinesScreen({super.key, this.studentId, this.embedded = false});

  @override
  Widget build(BuildContext context) {
    final canPay = context.watch<AppState>().user!.canManage && studentId == null;
    final body = Column(children: [
      DataBuilder<Map<String, num>>(
        load: () => LoanRepository().fineTotals(studentId: studentId),
        builder: (context, t) => Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Expanded(child: _Total('Collected', fmtMoney(t['collected']!), AppColors.success)),
            const SizedBox(width: 10),
            Expanded(child: _Total('Pending', fmtMoney(t['pending']!), AppColors.warning)),
            const SizedBox(width: 10),
            Expanded(child: _Total('Accruing', fmtMoney(t['accruing']!), AppColors.error)),
          ]),
        ),
      ),
      const TabBar(tabs: [Tab(text: 'Pending'), Tab(text: 'Paid')]),
      Expanded(
        child: TabBarView(children: [
          FinesList(status: 'PENDING', studentId: studentId, canPay: canPay),
          FinesList(status: 'PAID', studentId: studentId, canPay: false),
        ]),
      ),
    ]);
    return DefaultTabController(
      length: 2,
      child: embedded ? body : Scaffold(appBar: AppBar(title: const Text('Fine Management')), body: body),
    );
  }
}

class _Total extends StatelessWidget {
  final String label, value;
  final Color color;
  const _Total(this.label, this.value, this.color);
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(14)),
        child: Column(children: [
          FittedBox(child: Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color))),
          Text(label, style: TextStyle(fontSize: 12, color: color)),
        ]),
      );
}

class FinesList extends StatelessWidget {
  final String status;
  final int? studentId;
  final bool canPay;
  const FinesList({super.key, required this.status, this.studentId, this.canPay = false});

  Future<void> _pay(BuildContext context, FinePayment f) async {
    String mode = AppConst.paymentModes.first;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Mark fine as paid'),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${f.studentName} • ${fmtMoney(f.amount)}', style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: mode,
              decoration: inputDec('Payment mode'),
              items: [for (final m in AppConst.paymentModes) DropdownMenuItem(value: m, child: Text(m))],
              onChanged: (v) => setS(() => mode = v ?? mode),
            ),
            const SizedBox(height: 8),
            Text('Local record-keeping only. No online payment is processed.',
                style: TextStyle(fontSize: 12, color: Theme.of(ctx).hintColor)),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Mark paid')),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await LoanRepository().markPaid(f.id, mode);
      if (!context.mounted) return;
      context.read<AppState>().dataChanged();
      showMsg(context, 'Fine marked as paid');
    } on AppException catch (e) {
      showMsg(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DataBuilder<List<FinePayment>>(
      load: () => LoanRepository().fines(status: status, studentId: studentId),
      builder: (context, list) {
        if (list.isEmpty) {
          return EmptyState(
            icon: Icons.payments_outlined,
            title: status == 'PENDING' ? 'No pending fines' : 'No payments recorded',
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: list.length,
          itemBuilder: (_, i) {
            final f = list[i];
            return AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(f.bookTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700))),
                  Text(fmtMoney(f.amount), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: status == 'PAID' ? AppColors.success : AppColors.error)),
                ]),
                Text('${f.studentName} • ${f.admissionNumber}', style: TextStyle(color: Theme.of(context).hintColor, fontSize: 13)),
                const SizedBox(height: 8),
                Row(children: [
                  StatusChip(f.status),
                  const SizedBox(width: 10),
                  if (f.status == 'PAID') Text('${fmtDate(f.paymentDate)} • ${f.paymentMode ?? ''}', style: const TextStyle(fontSize: 12)),
                  const Spacer(),
                  if (canPay && f.status == 'PENDING')
                    FilledButton.tonal(onPressed: () => _pay(context, f), child: const Text('Mark paid')),
                ]),
              ]),
            );
          },
        );
      },
    );
  }
}
