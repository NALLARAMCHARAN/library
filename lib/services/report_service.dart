import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../core/constants/app_constants.dart';
import '../core/utils/helpers.dart';
import '../database/database_helper.dart';
import '../repositories/loan_repository.dart';

enum ReportType {
  totalBooks,
  availableBooks,
  issuedBooks,
  studentBorrowing,
  overdue,
  fineCollection,
  monthly,
  mostBorrowed,
}

extension ReportTypeInfo on ReportType {
  String get title => const {
        ReportType.totalBooks: 'Total Books',
        ReportType.availableBooks: 'Available Books',
        ReportType.issuedBooks: 'Issued Books',
        ReportType.studentBorrowing: 'Student Borrowing',
        ReportType.overdue: 'Overdue Books',
        ReportType.fineCollection: 'Fine Collection',
        ReportType.monthly: 'Monthly Transactions',
        ReportType.mostBorrowed: 'Most Borrowed Books',
      }[this]!;

  String get description => const {
        ReportType.totalBooks: 'Complete catalogue with copy counts',
        ReportType.availableBooks: 'Titles that can be issued right now',
        ReportType.issuedBooks: 'Books currently out on loan',
        ReportType.studentBorrowing: 'Borrowing activity for every student',
        ReportType.overdue: 'Late books with accrued fines',
        ReportType.fineCollection: 'Fines collected, by date and mode',
        ReportType.monthly: 'Issues and returns per month',
        ReportType.mostBorrowed: 'Top 20 books by number of loans',
      }[this]!;

  bool get usesDateFilter => this != ReportType.totalBooks && this != ReportType.availableBooks && this != ReportType.overdue;
}

class ReportData {
  final String title;
  final List<String> headers;
  final List<List<String>> rows;
  const ReportData(this.title, this.headers, this.rows);
}

class ReportService {
  static Future<ReportData> build(ReportType type, {DateTime? from, DateTime? to}) async {
    final db = await DatabaseHelper.instance.db;
    final loans = LoanRepository();

    String range(String col, List<Object?> args) {
      final parts = <String>[];
      if (from != null) {
        parts.add('date($col) >= ?');
        args.add(sqlDay(from));
      }
      if (to != null) {
        parts.add('date($col) <= ?');
        args.add(sqlDay(to));
      }
      return parts.join(' AND ');
    }

    switch (type) {
      case ReportType.totalBooks:
      case ReportType.availableBooks:
        final rows = await db.query('books',
            where: type == ReportType.availableBooks ? 'available_copies > 0' : null,
            orderBy: 'title COLLATE NOCASE');
        return ReportData(type.title,
            ['Code', 'Title', 'Type', 'Subject', 'Class', 'Shelf', 'Total', 'Available'], [
          for (final r in rows)
            [
              '${r['book_code']}',
              '${r['title']}',
              '${r['category']}',
              '${r['subject'] ?? ''}',
              '${r['class_level'] ?? ''}',
              '${r['shelf_number'] ?? ''}',
              '${r['total_copies']}',
              '${r['available_copies']}',
            ]
        ]);

      case ReportType.issuedBooks:
        final l = await loans.list(status: 'ACTIVE', from: from, to: to);
        return ReportData(type.title,
            ['Txn', 'Book', 'Student', 'Adm. No', 'Issue Date', 'Due Date'], [
          for (final x in l)
            [x.txnId, x.bookTitle, x.studentName, x.admissionNumber, fmtDate(x.issueDate), fmtDate(x.dueDate)]
        ]);

      case ReportType.overdue:
        final l = await loans.list(status: 'OVERDUE');
        return ReportData(type.title,
            ['Txn', 'Book', 'Student', 'Adm. No', 'Due Date', 'Days Late', 'Fine (Rs.)'], [
          for (final x in l)
            [x.txnId, x.bookTitle, x.studentName, x.admissionNumber, fmtDate(x.dueDate), '${x.overdueDays}', '${x.currentFine}']
        ]);

      case ReportType.studentBorrowing:
        final args = <Object?>[];
        final r = range('l.issue_date', args);
        final rows = await db.rawQuery('''
          SELECT s.name, s.admission_number, ('Class ' || s.class_name || '-' || COALESCE(s.section,'')) AS class_label,
                 COUNT(l.id) AS total,
                 COALESCE(SUM(CASE WHEN l.status='ISSUED' THEN 1 ELSE 0 END),0) AS current,
                 COALESCE(SUM(l.fine),0) AS fines
          FROM students s LEFT JOIN loans l ON l.student_id = s.id ${r.isEmpty ? '' : 'AND $r'}
          GROUP BY s.id ORDER BY total DESC, s.name COLLATE NOCASE''', args);
        return ReportData(type.title,
            ['Student', 'Adm. No', 'Class', 'Borrowed', 'Current', 'Fines (Rs.)'], [
          for (final x in rows)
            ['${x['name']}', '${x['admission_number']}', '${x['class_label']}', '${x['total']}', '${x['current']}', '${x['fines']}']
        ]);

      case ReportType.fineCollection:
        final f = await loans.fines(status: 'PAID', from: from, to: to);
        return ReportData(type.title,
            ['Student', 'Adm. No', 'Book', 'Amount (Rs.)', 'Paid On', 'Mode'], [
          for (final x in f)
            [x.studentName, x.admissionNumber, x.bookTitle, '${x.amount}', fmtDate(x.paymentDate), x.paymentMode ?? '']
        ]);

      case ReportType.monthly:
        final a1 = <Object?>[];
        final r1 = range('issue_date', a1);
        final issued = await db.rawQuery(
            "SELECT strftime('%Y-%m', issue_date) m, COUNT(*) c FROM loans ${r1.isEmpty ? '' : 'WHERE $r1'} GROUP BY m",
            a1);
        final a2 = <Object?>[];
        final r2 = range('return_date', a2);
        final returned = await db.rawQuery(
            "SELECT strftime('%Y-%m', return_date) m, COUNT(*) c, COALESCE(SUM(fine),0) f FROM loans WHERE return_date IS NOT NULL ${r2.isEmpty ? '' : 'AND $r2'} GROUP BY m",
            a2);
        final months = <String, List<int>>{};
        for (final r in issued) {
          months.putIfAbsent(r['m'] as String, () => [0, 0, 0])[0] = (r['c'] as num).toInt();
        }
        for (final r in returned) {
          final m = months.putIfAbsent(r['m'] as String, () => [0, 0, 0]);
          m[1] = (r['c'] as num).toInt();
          m[2] = (r['f'] as num).toInt();
        }
        final keys = months.keys.toList()..sort();
        return ReportData(type.title, ['Month', 'Issued', 'Returned', 'Fines (Rs.)'], [
          for (final k in keys)
            [DateFormat('MMM yyyy').format(DateTime.parse('$k-01')), '${months[k]![0]}', '${months[k]![1]}', '${months[k]![2]}']
        ]);

      case ReportType.mostBorrowed:
        final args = <Object?>[];
        final r = range('l.issue_date', args);
        final rows = await db.rawQuery('''
          SELECT b.book_code, b.title, b.author, COUNT(l.id) AS c
          FROM books b JOIN loans l ON l.book_id = b.id ${r.isEmpty ? '' : 'AND $r'}
          GROUP BY b.id ORDER BY c DESC, b.title COLLATE NOCASE LIMIT 20''', args);
        return ReportData(type.title, ['Code', 'Title', 'Author', 'Times Borrowed'], [
          for (final x in rows) ['${x['book_code']}', '${x['title']}', '${x['author']}', '${x['c']}']
        ]);
    }
  }

  static Future<Uint8List> toPdf(ReportData d, {DateTime? from, DateTime? to}) async {
    final doc = pw.Document();
    final period = (from == null && to == null)
        ? 'All dates'
        : '${from == null ? '…' : sqlDay(from)} to ${to == null ? '…' : sqlDay(to)}';
    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: const pw.EdgeInsets.all(28),
      build: (ctx) => [
        pw.Text('${AppConst.schoolFullName}, ${AppConst.schoolPlace}',
            style: pw.TextStyle(fontSize: 12, color: PdfColors.grey800)),
        pw.SizedBox(height: 2),
        pw.Text('School Library - ${d.title}',
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 4),
        pw.Text(
            'Generated ${DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now())}   |   Period: $period   |   Records: ${d.rows.length}',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
        pw.SizedBox(height: 12),
        if (d.rows.isEmpty)
          pw.Text('No records found.')
        else
          pw.TableHelper.fromTextArray(
            headers: d.headers,
            data: d.rows,
            headerStyle: pw.TextStyle(
                fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFF0B2545)),
            cellStyle: const pw.TextStyle(fontSize: 9),
            cellPadding: const pw.EdgeInsets.all(5),
            oddRowDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFF1F5F9)),
          ),
      ],
    ));
    return doc.save();
  }

  static String toCsv(ReportData d) {
    String esc(String s) => '"${s.replaceAll('"', '""')}"';
    final b = StringBuffer()..writeln(d.headers.map(esc).join(','));
    for (final r in d.rows) {
      b.writeln(r.map(esc).join(','));
    }
    return b.toString();
  }

  static String _fileName(ReportData d, String ext) =>
      '${d.title.replaceAll(' ', '_')}_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.$ext';

  static Future<File> _save(String name, List<int> bytes) async {
    final dir = Directory(p.join((await getApplicationDocumentsDirectory()).path, 'reports'));
    await dir.create(recursive: true);
    return File(p.join(dir.path, name))..writeAsBytesSync(bytes);
  }

  static Future<void> sharePdf(ReportData d, {DateTime? from, DateTime? to}) async {
    final f = await _save(_fileName(d, 'pdf'), await toPdf(d, from: from, to: to));
    await Share.shareXFiles([XFile(f.path)], text: d.title);
  }

  static Future<void> shareCsv(ReportData d) async {
    final f = await _save(_fileName(d, 'csv'), utf8.encode(toCsv(d)));
    await Share.shareXFiles([XFile(f.path)], text: d.title);
  }

  static Future<void> printReport(ReportData d, {DateTime? from, DateTime? to}) =>
      Printing.layoutPdf(
          onLayout: (_) => toPdf(d, from: from, to: to), name: _fileName(d, 'pdf'));
}
