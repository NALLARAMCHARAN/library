import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/core.dart';
import 'loan_actions.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});
  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  String _q = '';
  String _status = 'ALL';
  DateTimeRange? _range;
  Student? _student;
  Book? _book;

  Future<void> _pickRange() async {
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2015),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      initialDateRange: _range,
    );
    if (r != null) setState(() => _range = r);
  }

  @override
  Widget build(BuildContext context) {
    final f = DateFormat('dd MMM');
    return Scaffold(
      appBar: AppBar(title: const Text('Transactions')),
      body: Column(children: [
        SearchBox(hint: 'Search book, student, admission no. or TXN id', onChanged: (v) => setState(() => _q = v)),
        SizedBox(
          height: 44,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
            for (final s in ['ALL', 'ISSUED', 'OVERDUE', 'RETURNED'])
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoiceChip(label: Text(s == 'ALL' ? 'All' : s[0] + s.substring(1).toLowerCase()), selected: _status == s, onSelected: (_) => setState(() => _status = s)),
              ),
          ]),
        ),
        SizedBox(
          height: 44,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: InputChip(
                avatar: const Icon(Icons.date_range, size: 18),
                label: Text(_range == null ? 'Date' : '${f.format(_range!.start)} – ${f.format(_range!.end)}'),
                onPressed: _pickRange,
                onDeleted: _range == null ? null : () => setState(() => _range = null),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: InputChip(
                avatar: const Icon(Icons.person_outline, size: 18),
                label: Text(_student?.name ?? 'Student'),
                onPressed: () async {
                  final s = await showPicker<Student>(context,
                      title: 'Filter by student',
                      search: (q) => StudentRepository().list(q: q),
                      titleOf: (s) => s.name,
                      subtitleOf: (s) => s.admissionNumber);
                  if (s != null) setState(() => _student = s);
                },
                onDeleted: _student == null ? null : () => setState(() => _student = null),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: InputChip(
                avatar: const Icon(Icons.menu_book_outlined, size: 18),
                label: Text(_book?.title ?? 'Book'),
                onPressed: () async {
                  final b = await showPicker<Book>(context,
                      title: 'Filter by book',
                      search: (q) => BookRepository().list(q: q),
                      titleOf: (b) => b.title,
                      subtitleOf: (b) => '${b.bookCode} • ${b.author}');
                  if (b != null) setState(() => _book = b);
                },
                onDeleted: _book == null ? null : () => setState(() => _book = null),
              ),
            ),
          ]),
        ),
        Expanded(
          child: DataBuilder<List<Loan>>(
            depsKey: '$_q|$_status|$_range|${_student?.id}|${_book?.id}',
            load: () => LoanRepository().list(
              q: _q,
              status: _status,
              studentId: _student?.id,
              bookId: _book?.id,
              from: _range?.start,
              to: _range?.end,
            ),
            builder: (context, list) {
              if (list.isEmpty) {
                return const EmptyState(icon: Icons.receipt_long_outlined, title: 'No transactions found', subtitle: 'Try changing the filters.');
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: list.length,
                itemBuilder: (_, i) => LoanTile(loan: list[i], showStudent: true, onTap: () => showLoanDetails(context, list[i])),
              );
            },
          ),
        ),
      ]),
    );
  }
}
