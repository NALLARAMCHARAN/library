import 'package:flutter/material.dart';
import '../../core/core.dart';
import '../qr_scanner/scanner_screen.dart';
import 'loan_actions.dart';

class ReturnScreen extends StatefulWidget {
  final String? bookCode;
  const ReturnScreen({super.key, this.bookCode});
  @override
  State<ReturnScreen> createState() => _ReturnScreenState();
}

class _ReturnScreenState extends State<ReturnScreen> {
  String _q = '';
  String? _code;

  @override
  void initState() {
    super.initState();
    _code = widget.bookCode;
  }

  Future<void> _scan() async {
    final code = await go<String>(context, const ScannerScreen(pick: true));
    if (code != null && mounted) setState(() => _code = code);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Return Book')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(children: [
            Expanded(
              child: TextField(
                onChanged: (v) => setState(() => _q = v),
                decoration: inputDec('Search active loans', icon: Icons.search),
              ),
            ),
            const SizedBox(width: 10),
            IconButton.filled(onPressed: _scan, icon: const Icon(Icons.qr_code_scanner), tooltip: 'Scan QR'),
          ]),
        ),
        if (_code != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: InputChip(label: Text('Book: $_code'), onDeleted: () => setState(() => _code = null)),
            ),
          ),
        Expanded(
          child: DataBuilder<List<Loan>>(
            depsKey: '$_q|$_code',
            load: () => LoanRepository().list(q: _q, status: 'ACTIVE', bookCode: _code),
            builder: (context, list) {
              if (list.isEmpty) {
                return EmptyState(
                  icon: Icons.move_to_inbox_outlined,
                  title: _code != null ? 'No active loan for $_code' : 'No active loans',
                  subtitle: 'Books waiting to be returned appear here.',
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: list.length,
                itemBuilder: (_, i) => LoanTile(
                  loan: list[i],
                  showStudent: true,
                  onTap: () => confirmReturn(context, list[i]),
                  trailing: const Padding(
                    padding: EdgeInsets.only(left: 8),
                    child: Icon(Icons.chevron_right, size: 18),
                  ),
                ),
              );
            },
          ),
        ),
      ]),
    );
  }
}
