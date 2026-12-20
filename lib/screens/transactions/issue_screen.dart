import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/core.dart';
import '../qr_scanner/scanner_screen.dart';

class IssueScreen extends StatefulWidget {
  final int? bookId;
  final int? studentId;
  const IssueScreen({super.key, this.bookId, this.studentId});
  @override
  State<IssueScreen> createState() => _IssueScreenState();
}

class _IssueScreenState extends State<IssueScreen> {
  Student? _student;
  Book? _book;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.bookId != null) {
      BookRepository().get(widget.bookId!).then((b) {
        if (mounted) setState(() => _book = b);
      });
    }
    if (widget.studentId != null) {
      StudentRepository().get(widget.studentId!).then((s) {
        if (mounted) setState(() => _student = s);
      });
    }
  }

  Future<void> _pickStudent() async {
    final s = await showPicker<Student>(context,
        title: 'Select student',
        search: (q) => StudentRepository().list(q: q),
        titleOf: (s) => s.name,
        subtitleOf: (s) => '${s.classLabel} • Roll ${s.rollNumber} • ${s.admissionNumber}');
    if (s != null) setState(() => _student = s);
  }

  Future<void> _pickBook() async {
    final b = await showPicker<Book>(context,
        title: 'Select book',
        search: (q) => BookRepository().list(q: q),
        titleOf: (b) => b.title,
        subtitleOf: (b) => '${b.bookCode} • ${b.availableCopies}/${b.totalCopies} available');
    if (b != null) setState(() => _book = b);
  }

  Future<void> _scan() async {
    final code = await go<String>(context, const ScannerScreen(pick: true));
    if (code == null || !mounted) return;
    final b = await BookRepository().getByCode(code);
    if (!mounted) return;
    if (b == null) {
      showMsg(context, 'Book not found', error: true);
    } else {
      setState(() => _book = b);
    }
  }

  Future<void> _issue() async {
    final b = _book!, s = _student!;
    final ok = await confirmDialog(context,
        title: 'Confirm issue',
        message: 'Issue "${b.title}" to ${s.name}?\nDue in ${AppConst.loanDays} days.',
        confirmLabel: 'Issue');
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      final loan = await LoanRepository().issue(b.id!, s.id!);
      if (!mounted) return;
      context.read<AppState>().dataChanged();
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.check_circle, color: AppColors.success, size: 48),
          title: const Text('Book issued'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            InfoRow('Transaction', loan.txnId),
            InfoRow('Book', loan.bookTitle),
            InfoRow('Student', loan.studentName),
            InfoRow('Issue date', fmtDate(loan.issueDate)),
            InfoRow('Due date', fmtDate(loan.dueDate)),
          ]),
          actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Done'))],
        ),
      );
      if (!mounted) return;
      final refreshed = await BookRepository().get(b.id!);
      if (mounted) setState(() { _book = refreshed; });
    } on AppException catch (e) {
      if (mounted) showMsg(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = _book;
    final s = _student;
    final canIssue = b != null && s != null && b.availableCopies > 0 && !_busy;
    return Scaffold(
      appBar: AppBar(title: const Text('Issue Book')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const SectionHeader('1. Student'),
        AppCard(
          child: s == null
              ? Row(children: [
                  const Expanded(child: Text('No student selected')),
                  FilledButton.tonalIcon(onPressed: _pickStudent, icon: const Icon(Icons.search), label: const Text('Select')),
                ])
              : Row(children: [
                  const CircleAvatar(backgroundColor: AppColors.softBlue, child: Icon(Icons.person, color: AppColors.navy)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(s.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text('${s.classLabel} • Roll ${s.rollNumber} • ${s.admissionNumber}', style: TextStyle(color: Theme.of(context).hintColor, fontSize: 13)),
                    ]),
                  ),
                  TextButton(onPressed: _pickStudent, child: const Text('Change')),
                ]),
        ),
        const SectionHeader('2. Book'),
        AppCard(
          child: b == null
              ? Column(children: [
                  const Text('Scan the book QR code or search manually'),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: FilledButton.icon(onPressed: _scan, icon: const Icon(Icons.qr_code_scanner), label: const Text('Scan QR'))),
                    const SizedBox(width: 10),
                    Expanded(child: FilledButton.tonalIcon(onPressed: _pickBook, icon: const Icon(Icons.search), label: const Text('Search'))),
                  ]),
                ])
              : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(b.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  Text(b.author, style: TextStyle(color: Theme.of(context).hintColor)),
                  const SizedBox(height: 8),
                  InfoRow('Code', b.bookCode),
                  InfoRow('Shelf', b.shelfNumber),
                  InfoRow('Available', '${b.availableCopies} of ${b.totalCopies}'),
                  if (b.availableCopies == 0)
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text('No copies available', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w700)),
                    ),
                  Row(children: [
                    TextButton.icon(onPressed: _scan, icon: const Icon(Icons.qr_code_scanner), label: const Text('Scan another')),
                    TextButton.icon(onPressed: _pickBook, icon: const Icon(Icons.search), label: const Text('Search')),
                  ]),
                ]),
        ),
        const SectionHeader('3. Confirm'),
        AppCard(
          child: Column(children: [
            InfoRow('Loan period', '${AppConst.loanDays} days'),
            InfoRow('Late fine', '${fmtMoney(AppConst.finePerDay)} per day'),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton.icon(onPressed: canIssue ? _issue : null, icon: const Icon(Icons.outbox), label: const Text('Issue book')),
            ),
          ]),
        ),
      ]),
    );
  }
}
