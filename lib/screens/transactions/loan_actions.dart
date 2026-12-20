import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/core.dart';

class LoanTile extends StatelessWidget {
  final Loan loan;
  final bool showStudent;
  final bool showBook;
  final VoidCallback? onTap;
  final Widget? trailing;
  const LoanTile({super.key, required this.loan, this.showStudent = false, this.showBook = true, this.onTap, this.trailing});

  @override
  Widget build(BuildContext context) {
    final hint = Theme.of(context).hintColor;
    final overdue = loan.effectiveStatus == 'OVERDUE';
    return AppCard(
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(
              showBook ? loan.bookTitle : loan.studentName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
          ),
          StatusChip(loan.effectiveStatus),
        ]),
        if (showStudent && showBook)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text('${loan.studentName} • ${loan.admissionNumber}', style: TextStyle(color: hint, fontSize: 13)),
          ),
        const SizedBox(height: 8),
        Row(children: [
          Icon(Icons.event, size: 15, color: hint),
          const SizedBox(width: 4),
          Text(loan.isReturned ? 'Returned ${fmtDate(loan.returnDate)}' : 'Due ${fmtDate(loan.dueDate)}',
              style: TextStyle(fontSize: 12, color: overdue ? AppColors.error : hint, fontWeight: overdue ? FontWeight.w700 : FontWeight.normal)),
          const Spacer(),
          if (loan.currentFine > 0)
            Text('Fine ${fmtMoney(loan.currentFine)}', style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.w700, fontSize: 12)),
          if (trailing != null) trailing!,
        ]),
      ]),
    );
  }
}

Future<void> showLoanDetails(BuildContext context, Loan loan) {
  final user = context.read<AppState>().user!;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (ctx) => Padding(
      padding: const EdgeInsets.all(20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(loan.txnId, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
          StatusChip(loan.effectiveStatus),
        ]),
        const Divider(height: 24),
        InfoRow('Book', '${loan.bookTitle} (${loan.bookCode})'),
        if (!user.isStudent) InfoRow('Student', '${loan.studentName} (${loan.admissionNumber})'),
        InfoRow('Issue date', fmtDate(loan.issueDate)),
        InfoRow('Due date', fmtDate(loan.dueDate)),
        InfoRow('Return date', fmtDate(loan.returnDate)),
        InfoRow('Overdue days', '${loan.overdueDays}'),
        InfoRow('Fine', fmtMoney(loan.currentFine)),
        const SizedBox(height: 12),
        if (user.canManage && !loan.isReturned)
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton.icon(
              icon: const Icon(Icons.move_to_inbox),
              label: const Text('Return this book'),
              onPressed: () {
                Navigator.pop(ctx);
                confirmReturn(context, loan);
              },
            ),
          ),
      ]),
    ),
  );
}

Future<void> confirmReturn(BuildContext context, Loan loan) async {
  final fine = loan.currentFine;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Confirm return'),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        InfoRow('Transaction', loan.txnId),
        InfoRow('Book', loan.bookTitle),
        InfoRow('Student', '${loan.studentName}\n${loan.admissionNumber}'),
        InfoRow('Issued', fmtDate(loan.issueDate)),
        InfoRow('Due', fmtDate(loan.dueDate)),
        InfoRow('Overdue days', '${loan.overdueDays}'),
        const Divider(),
        Text(
          fine > 0 ? 'Fine: ${fmtMoney(fine)}  (${loan.overdueDays} days × ${fmtMoney(AppConst.finePerDay)})' : 'No fine',
          style: TextStyle(fontWeight: FontWeight.w800, color: fine > 0 ? AppColors.error : AppColors.success),
        ),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Confirm return')),
      ],
    ),
  );
  if (ok != true || !context.mounted) return;
  try {
    final charged = await LoanRepository().returnLoan(loan.id);
    if (!context.mounted) return;
    context.read<AppState>().dataChanged();
    showMsg(context, charged > 0 ? 'Book returned. Fine recorded: ${fmtMoney(charged)}' : 'Book returned successfully');
  } on AppException catch (e) {
    showMsg(context, e.message, error: true);
  }
}
