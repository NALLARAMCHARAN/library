import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/core.dart';

class ReportViewScreen extends StatefulWidget {
  final ReportType type;
  const ReportViewScreen({super.key, required this.type});
  @override
  State<ReportViewScreen> createState() => _ReportViewScreenState();
}

class _ReportViewScreenState extends State<ReportViewScreen> {
  DateTimeRange? _range;
  String _q = '';
  int? _sortCol;
  bool _asc = true;

  Future<void> _pickRange() async {
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2015),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      initialDateRange: _range,
    );
    if (r != null) setState(() => _range = r);
  }

  List<List<String>> _prepare(ReportData d) {
    var rows = d.rows.where((r) => _q.isEmpty || r.any((c) => c.toLowerCase().contains(_q.toLowerCase()))).toList();
    if (_sortCol != null) {
      final i = _sortCol!;
      rows.sort((a, b) {
        final na = num.tryParse(a[i]), nb = num.tryParse(b[i]);
        final c = (na != null && nb != null) ? na.compareTo(nb) : a[i].toLowerCase().compareTo(b[i].toLowerCase());
        return _asc ? c : -c;
      });
    }
    return rows;
  }

  Future<void> _run(Future<void> Function() job) async {
    try {
      await job();
    } catch (e) {
      if (mounted) showMsg(context, 'Could not complete this action on this device', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.type;
    final f = DateFormat('dd MMM yyyy');
    return Scaffold(
      appBar: AppBar(title: Text(t.title)),
      body: DataBuilder<ReportData>(
        depsKey: '${_range?.start}|${_range?.end}',
        load: () => ReportService.build(t, from: _range?.start, to: _range?.end),
        builder: (context, d) {
          final rows = _prepare(d);
          final data = ReportData(d.title, d.headers, rows);
          return Column(children: [
            SearchBox(hint: 'Search in report', onChanged: (v) => setState(() => _q = v)),
            if (t.usesDateFilter)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: InputChip(
                    avatar: const Icon(Icons.date_range, size: 18),
                    label: Text(_range == null ? 'Filter by date' : '${f.format(_range!.start)} – ${f.format(_range!.end)}'),
                    onPressed: _pickRange,
                    onDeleted: _range == null ? null : () => setState(() => _range = null),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Row(children: [
                Text('${rows.length} records', style: TextStyle(color: Theme.of(context).hintColor)),
                const Spacer(),
                IconButton(
                  tooltip: 'Print',
                  icon: const Icon(Icons.print_outlined),
                  onPressed: () => _run(() => ReportService.printReport(data, from: _range?.start, to: _range?.end)),
                ),
                IconButton(
                  tooltip: 'Export PDF',
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  onPressed: () => _run(() => ReportService.sharePdf(data, from: _range?.start, to: _range?.end)),
                ),
                IconButton(
                  tooltip: 'Export CSV',
                  icon: const Icon(Icons.table_view_outlined),
                  onPressed: () => _run(() => ReportService.shareCsv(data)),
                ),
              ]),
            ),
            Expanded(
              child: rows.isEmpty
                  ? const EmptyState(icon: Icons.insert_chart_outlined, title: 'No data for this report')
                  : SingleChildScrollView(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: DataTable(
                          sortColumnIndex: _sortCol,
                          sortAscending: _asc,
                          headingTextStyle: const TextStyle(fontWeight: FontWeight.w800),
                          columns: [
                            for (var i = 0; i < d.headers.length; i++)
                              DataColumn(
                                label: Text(d.headers[i]),
                                onSort: (c, asc) => setState(() {
                                  _sortCol = c;
                                  _asc = asc;
                                }),
                              ),
                          ],
                          rows: [
                            for (final r in rows) DataRow(cells: [for (final c in r) DataCell(Text(c))]),
                          ],
                        ),
                      ),
                    ),
            ),
          ]);
        },
      ),
    );
  }
}
