import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../../core/core.dart';
import '../books/book_detail_screen.dart';
import '../transactions/issue_screen.dart';
import '../transactions/return_screen.dart';

/// [pick] = true: pops with the scanned book code instead of showing details.
class ScannerScreen extends StatefulWidget {
  final bool pick;
  const ScannerScreen({super.key, this.pick = false});
  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final MobileScannerController _ctl = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.normal,
  );
  final _manual = TextEditingController();
  bool _busy = false;
  bool _torch = false;

  @override
  void dispose() {
    _ctl.dispose();
    _manual.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture cap) async {
    if (_busy || cap.barcodes.isEmpty) return;
    final raw = cap.barcodes.first.rawValue;
    if (raw == null) return;
    _busy = true;
    await _handle(raw);
    await Future.delayed(const Duration(milliseconds: 1200));
    _busy = false;
  }

  Future<void> _handle(String raw) async {
    final code = QrService.parse(raw);
    if (code == null) {
      showMsg(context, 'Invalid QR code. This is not a Smart Library book code.', error: true);
      return;
    }
    if (widget.pick) {
      Navigator.pop(context, code);
      return;
    }
    final book = await BookRepository().getByCode(code);
    if (!mounted) return;
    if (book == null) {
      showMsg(context, 'Book not found', error: true);
      return;
    }
    await _showResult(book);
  }

  Future<void> _showResult(Book book) async {
    final user = context.read<AppState>().user!;
    final active = await LoanRepository().list(bookId: book.id, status: 'ACTIVE');
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(book.title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
          Text(book.author, style: TextStyle(color: Theme.of(context).hintColor)),
          const Divider(height: 24),
          InfoRow('Book code', book.bookCode),
          InfoRow('Category', book.category),
          InfoRow('Shelf', book.shelfNumber),
          InfoRow('Availability', '${book.availableCopies} of ${book.totalCopies} copies available'),
          const SizedBox(height: 12),
          Row(children: [
            if (user.canManage) ...[
              Expanded(
                child: FilledButton.icon(
                  onPressed: book.availableCopies > 0
                      ? () {
                          Navigator.pop(ctx);
                          go(context, IssueScreen(bookId: book.id));
                        }
                      : null,
                  icon: const Icon(Icons.outbox),
                  label: const Text('Issue'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: active.isNotEmpty
                      ? () {
                          Navigator.pop(ctx);
                          go(context, ReturnScreen(bookCode: book.bookCode));
                        }
                      : null,
                  icon: const Icon(Icons.move_to_inbox),
                  label: const Text('Return'),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: OutlinedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  go(context, BookDetailScreen(bookId: book.id!));
                },
                child: const Text('Details'),
              ),
            ),
          ]),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(widget.pick ? 'Scan book QR' : 'Scan QR Code'),
        actions: [
          IconButton(
            icon: Icon(_torch ? Icons.flash_on : Icons.flash_off),
            onPressed: () async {
              await _ctl.toggleTorch();
              setState(() => _torch = !_torch);
            },
          ),
          IconButton(icon: const Icon(Icons.cameraswitch_outlined), onPressed: () => _ctl.switchCamera()),
        ],
      ),
      body: Stack(children: [
        MobileScanner(
          controller: _ctl,
          onDetect: _onDetect,
          errorBuilder: (ctx, err, child) => const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Camera unavailable. Allow camera permission in Settings, or enter the book code below.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white),
              ),
            ),
          ),
        ),
        Center(
          child: Container(
            width: 240,
            height: 240,
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.teal, width: 3),
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            color: Colors.black87,
            padding: EdgeInsets.fromLTRB(16, 12, 16, MediaQuery.of(context).padding.bottom + 12),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _manual,
                  textCapitalization: TextCapitalization.characters,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Or type book code (e.g. BK001)',
                    hintStyle: const TextStyle(color: Colors.white54),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.white38)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.teal)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: () {
                  final t = _manual.text.trim();
                  if (t.isEmpty) return;
                  _handle(t.toUpperCase().startsWith('BOOK:') ? t : 'BOOK:$t');
                },
                icon: const Icon(Icons.search),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}
