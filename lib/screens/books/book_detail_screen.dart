import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/core.dart';
import '../transactions/issue_screen.dart';
import '../transactions/loan_actions.dart';
import '../transactions/return_screen.dart';
import 'book_form_screen.dart';

class _BookData {
  final Book? book;
  final List<Loan> active;
  _BookData(this.book, this.active);
}

class BookDetailScreen extends StatelessWidget {
  final int bookId;
  const BookDetailScreen({super.key, required this.bookId});

  Future<_BookData> _load() async {
    final b = await BookRepository().get(bookId);
    final l = b == null ? <Loan>[] : await LoanRepository().list(bookId: bookId, status: 'ACTIVE');
    return _BookData(b, l);
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppState>().user!;
    return DataBuilder<_BookData>(
      load: _load,
      builder: (context, d) {
        final b = d.book;
        if (b == null) {
          return Scaffold(appBar: AppBar(), body: const EmptyState(icon: Icons.search_off, title: 'Book not found'));
        }
        return Scaffold(
          appBar: AppBar(
            title: const Text('Book Details'),
            actions: [
              if (user.canManage)
                IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => go(context, BookFormScreen(book: b))),
              if (user.isAdmin)
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: AppColors.error),
                  onPressed: () async {
                    final ok = await confirmDialog(context,
                        title: 'Delete book', message: 'Delete "${b.title}" permanently?', confirmLabel: 'Delete', danger: true);
                    if (!ok || !context.mounted) return;
                    try {
                      await BookRepository().delete(b.id!);
                      if (!context.mounted) return;
                      context.read<AppState>().dataChanged();
                      Navigator.pop(context);
                      showMsg(context, 'Book deleted');
                    } on AppException catch (e) {
                      showMsg(context, e.message, error: true);
                    }
                  },
                ),
            ],
          ),
          body: ListView(padding: const EdgeInsets.all(16), children: [
            AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(b.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                Text(b.author, style: TextStyle(color: Theme.of(context).hintColor, fontSize: 15)),
                const SizedBox(height: 12),
                Row(children: [
                  _Count('Total', b.totalCopies, AppColors.navy),
                  _Count('Available', b.availableCopies, AppColors.success),
                  _Count('Issued', b.issuedCopies, AppColors.teal),
                ]),
                const Divider(height: 28),
                InfoRow('Book code', b.bookCode),
                InfoRow('Book type', b.category),
                InfoRow('Subject', b.subject),
                InfoRow('Class / level', b.classLevel),
                InfoRow('Medium', b.language),
                InfoRow('Publisher', b.publisher),
                InfoRow('ISBN', b.isbn),
                InfoRow('Edition', b.edition),
                InfoRow('Year', b.publicationYear == 0 ? '' : '${b.publicationYear}'),
                InfoRow('Shelf', b.shelfNumber),
                if (b.description.isNotEmpty) InfoRow('Description', b.description),
              ]),
            ),
            AppCard(
              child: Column(children: [
                const Text('QR Code', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 12),
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.all(10),
                  child: QrImageView(data: b.qrPayload, size: 190, backgroundColor: Colors.white),
                ),
                const SizedBox(height: 6),
                Text(b.qrPayload, style: const TextStyle(fontWeight: FontWeight.w600, letterSpacing: 1)),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.save_alt),
                    label: const Text('Save'),
                    onPressed: () async {
                      try {
                        final f = await QrService.saveQr(b);
                        if (context.mounted) showMsg(context, 'Saved to ${f.path}');
                      } catch (e) {
                        if (context.mounted) showMsg(context, 'Could not save QR image', error: true);
                      }
                    },
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.share),
                    label: const Text('Share'),
                    onPressed: () async {
                      try {
                        final f = await QrService.saveQr(b);
                        await Share.shareXFiles([XFile(f.path)], text: '${b.title} (${b.bookCode})');
                      } catch (e) {
                        if (context.mounted) showMsg(context, 'Could not share QR image', error: true);
                      }
                    },
                  ),
                  if (user.canManage)
                    OutlinedButton.icon(
                      icon: const Icon(Icons.print),
                      label: const Text('Print label'),
                      onPressed: () async {
                        try {
                          await QrService.printLabel(b);
                        } catch (e) {
                          if (context.mounted) showMsg(context, 'Printing is not available', error: true);
                        }
                      },
                    ),
                ]),
              ]),
            ),
            if (user.canManage) ...[
              Row(children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: b.availableCopies > 0 ? () => go(context, IssueScreen(bookId: b.id)) : null,
                    icon: const Icon(Icons.outbox),
                    label: const Text('Issue'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: d.active.isNotEmpty ? () => go(context, ReturnScreen(bookCode: b.bookCode)) : null,
                    icon: const Icon(Icons.move_to_inbox),
                    label: const Text('Return'),
                  ),
                ),
              ]),
              SectionHeader('Currently issued (${d.active.length})'),
              if (d.active.isEmpty)
                const AppCard(child: Text('No active loans for this book.'))
              else
                ...d.active.map((l) => LoanTile(loan: l, showStudent: true, showBook: false, onTap: () => showLoanDetails(context, l))),
            ],
          ]),
        );
      },
    );
  }
}

class _Count extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  const _Count(this.label, this.value, this.color);
  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
          child: Column(children: [
            Text('$value', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color)),
            Text(label, style: TextStyle(fontSize: 12, color: color)),
          ]),
        ),
      );
}
