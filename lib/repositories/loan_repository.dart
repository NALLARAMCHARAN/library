import 'package:intl/intl.dart';
import 'package:sqflite/sqflite.dart';
import '../core/constants/app_constants.dart';
import '../core/utils/helpers.dart';
import '../database/database_helper.dart';
import '../models/models.dart';

class LoanRepository {
  Future<Database> get _db => DatabaseHelper.instance.db;

  static const _select = '''
    SELECT l.*, b.title AS book_title, b.book_code AS book_code,
           s.name AS student_name, s.admission_number AS admission_number
    FROM loans l
    JOIN books b ON b.id = l.book_id
    JOIN students s ON s.id = l.student_id''';

  /// status: ALL | ACTIVE (not returned) | ISSUED (active, not overdue) | OVERDUE | RETURNED
  Future<List<Loan>> list({
    String q = '',
    String status = 'ALL',
    int? studentId,
    int? bookId,
    String? bookCode,
    DateTime? from,
    DateTime? to,
    int? limit,
  }) async {
    final db = await _db;
    final w = <String>[];
    final a = <Object?>[];
    if (q.trim().isNotEmpty) {
      final like = '%${q.trim()}%';
      w.add('(b.title LIKE ? OR b.book_code LIKE ? OR s.name LIKE ? OR s.admission_number LIKE ? OR CAST(l.id AS TEXT) = ?)');
      a.addAll([like, like, like, like, q.trim()]);
    }
    switch (status) {
      case 'ACTIVE':
        w.add("l.status = 'ISSUED'");
        break;
      case 'ISSUED':
        w.add("l.status = 'ISSUED' AND date(l.due_date) >= date('now','localtime')");
        break;
      case 'OVERDUE':
        w.add("l.status = 'ISSUED' AND date(l.due_date) < date('now','localtime')");
        break;
      case 'RETURNED':
        w.add("l.status = 'RETURNED'");
        break;
    }
    if (studentId != null) {
      w.add('l.student_id = ?');
      a.add(studentId);
    }
    if (bookId != null) {
      w.add('l.book_id = ?');
      a.add(bookId);
    }
    if (bookCode != null) {
      w.add('UPPER(b.book_code) = ?');
      a.add(bookCode.toUpperCase());
    }
    if (from != null) {
      w.add('date(l.issue_date) >= ?');
      a.add(sqlDay(from));
    }
    if (to != null) {
      w.add('date(l.issue_date) <= ?');
      a.add(sqlDay(to));
    }
    final rows = await db.rawQuery(
        '$_select ${w.isEmpty ? '' : 'WHERE ${w.join(' AND ')}'} ORDER BY l.id DESC ${limit != null ? 'LIMIT $limit' : ''}',
        a);
    return rows.map(Loan.fromMap).toList();
  }

  Future<Loan> issue(int bookId, int studentId) async {
    final db = await _db;
    late int id;
    await db.transaction((txn) async {
      final b = await txn.query('books', where: 'id = ?', whereArgs: [bookId]);
      if (b.isEmpty) throw AppException('Book not found');
      final s = await txn.query('students', where: 'id = ?', whereArgs: [studentId]);
      if (s.isEmpty) throw AppException('Student not found');
      if ((b.first['available_copies'] as num) <= 0) {
        throw AppException('No copies of this book are currently available');
      }
      final dup = await txn.rawQuery(
          "SELECT COUNT(*) c FROM loans WHERE book_id = ? AND student_id = ? AND status = 'ISSUED'",
          [bookId, studentId]);
      if ((dup.first['c'] as num) > 0) {
        throw AppException('This student already has this book issued');
      }
      final now = DateTime.now();
      id = await txn.insert('loans', {
        'book_id': bookId,
        'student_id': studentId,
        'issue_date': sqlDateTime(now),
        'due_date': sqlDay(now.add(const Duration(days: AppConst.loanDays))),
        'fine': 0,
        'status': 'ISSUED',
      });
      await txn.rawUpdate(
          'UPDATE books SET available_copies = available_copies - 1 WHERE id = ?', [bookId]);
    });
    final rows = await db.rawQuery('$_select WHERE l.id = ?', [id]);
    return Loan.fromMap(rows.first);
  }

  /// Returns the fine charged (0 if none).
  Future<int> returnLoan(int loanId) async {
    final db = await _db;
    late int fine;
    await db.transaction((txn) async {
      final r = await txn.query('loans', where: 'id = ?', whereArgs: [loanId]);
      if (r.isEmpty) throw AppException('Transaction not found');
      final loan = Loan.fromMap(r.first);
      if (loan.isReturned) throw AppException('This book has already been returned');
      final now = DateTime.now();
      final days = dateOnly(now).difference(dateOnly(DateTime.parse(loan.dueDate))).inDays;
      fine = days > 0 ? days * AppConst.finePerDay : 0;
      await txn.update(
          'loans',
          {'return_date': sqlDateTime(now), 'fine': fine, 'status': 'RETURNED'},
          where: 'id = ?',
          whereArgs: [loanId]);
      await txn.rawUpdate(
          'UPDATE books SET available_copies = available_copies + 1 WHERE id = ?', [loan.bookId]);
      if (fine > 0) {
        await txn.insert('fine_payments', {
          'loan_id': loanId,
          'amount': fine,
          'status': 'PENDING',
        });
      }
    });
    return fine;
  }

  // ---------------------------------------------------------------- fines

  Future<List<FinePayment>> fines({
    String status = 'PENDING',
    int? studentId,
    DateTime? from,
    DateTime? to,
  }) async {
    final db = await _db;
    final w = <String>['f.status = ?'];
    final a = <Object?>[status];
    if (studentId != null) {
      w.add('l.student_id = ?');
      a.add(studentId);
    }
    if (from != null) {
      w.add('date(f.payment_date) >= ?');
      a.add(sqlDay(from));
    }
    if (to != null) {
      w.add('date(f.payment_date) <= ?');
      a.add(sqlDay(to));
    }
    final rows = await db.rawQuery('''
      SELECT f.*, b.title AS book_title, s.name AS student_name, s.admission_number AS admission_number
      FROM fine_payments f
      JOIN loans l ON l.id = f.loan_id
      JOIN books b ON b.id = l.book_id
      JOIN students s ON s.id = l.student_id
      WHERE ${w.join(' AND ')}
      ORDER BY f.id DESC''', a);
    return rows.map(FinePayment.fromMap).toList();
  }

  Future<void> markPaid(int paymentId, String mode) async {
    final db = await _db;
    final n = await db.update(
        'fine_payments',
        {'status': 'PAID', 'payment_date': sqlDateTime(DateTime.now()), 'payment_mode': mode},
        where: 'id = ? AND status = ?',
        whereArgs: [paymentId, 'PENDING']);
    if (n == 0) throw AppException('This fine was already paid');
  }

  Future<num> _one(String sql, [List<Object?>? args]) async {
    final db = await _db;
    final r = await db.rawQuery(sql, args);
    return (r.first.values.first as num?) ?? 0;
  }

  /// pending (recorded, unpaid) / collected / accruing (overdue, not yet returned)
  Future<Map<String, num>> fineTotals({int? studentId}) async {
    final sf = studentId == null ? '' : ' AND l.student_id = $studentId';
    final pending = await _one(
        "SELECT COALESCE(SUM(f.amount),0) FROM fine_payments f JOIN loans l ON l.id=f.loan_id WHERE f.status='PENDING'$sf");
    final collected = await _one(
        "SELECT COALESCE(SUM(f.amount),0) FROM fine_payments f JOIN loans l ON l.id=f.loan_id WHERE f.status='PAID'$sf");
    final days = await _one('''
      SELECT COALESCE(SUM(CAST(julianday(date('now','localtime')) - julianday(date(l.due_date)) AS INTEGER)),0)
      FROM loans l WHERE l.status='ISSUED' AND date(l.due_date) < date('now','localtime')$sf''');
    final accruing = days * AppConst.finePerDay;
    return {
      'pending': pending,
      'collected': collected,
      'accruing': accruing,
      'outstanding': pending + accruing,
    };
  }

  // ---------------------------------------------------------------- stats

  Future<Map<String, num>> dashboardStats() async {
    final totals = await fineTotals();
    return {
      'titles': await _one('SELECT COUNT(*) FROM books'),
      'totalBooks': await _one('SELECT COALESCE(SUM(total_copies),0) FROM books'),
      'availableBooks': await _one('SELECT COALESCE(SUM(available_copies),0) FROM books'),
      'issuedBooks': await _one(
          'SELECT COALESCE(SUM(total_copies - available_copies),0) FROM books'),
      'students': await _one('SELECT COUNT(*) FROM students'),
      'librarians': await _one('SELECT COUNT(*) FROM librarians'),
      'activeLoans': await _one("SELECT COUNT(*) FROM loans WHERE status='ISSUED'"),
      'overdue': await _one(
          "SELECT COUNT(*) FROM loans WHERE status='ISSUED' AND date(due_date) < date('now','localtime')"),
      'fines': totals['outstanding']!,
    };
  }

  Future<Map<String, num>> studentStats(int studentId) async {
    final totals = await fineTotals(studentId: studentId);
    return {
      'total': await _one('SELECT COUNT(*) FROM loans WHERE student_id = ?', [studentId]),
      'current': await _one(
          "SELECT COUNT(*) FROM loans WHERE student_id = ? AND status='ISSUED'", [studentId]),
      'returned': await _one(
          "SELECT COUNT(*) FROM loans WHERE student_id = ? AND status='RETURNED'", [studentId]),
      'overdue': await _one(
          "SELECT COUNT(*) FROM loans WHERE student_id = ? AND status='ISSUED' AND date(due_date) < date('now','localtime')",
          [studentId]),
      'fines': totals['outstanding']!,
    };
  }

  /// Last [months] months: label, issued, returned.
  Future<List<Map<String, dynamic>>> monthly({int months = 6}) async {
    final db = await _db;
    final issued = await db.rawQuery(
        "SELECT strftime('%Y-%m', issue_date) m, COUNT(*) c FROM loans GROUP BY m");
    final returned = await db.rawQuery(
        "SELECT strftime('%Y-%m', return_date) m, COUNT(*) c FROM loans WHERE return_date IS NOT NULL GROUP BY m");
    final im = {for (final r in issued) r['m'] as String: (r['c'] as num).toInt()};
    final rm = {for (final r in returned) r['m'] as String: (r['c'] as num).toInt()};
    final now = DateTime.now();
    final out = <Map<String, dynamic>>[];
    for (var i = months - 1; i >= 0; i--) {
      final d = DateTime(now.year, now.month - i, 1);
      final key = DateFormat('yyyy-MM').format(d);
      out.add({
        'key': key,
        'label': DateFormat('MMM').format(d),
        'issued': im[key] ?? 0,
        'returned': rm[key] ?? 0,
      });
    }
    return out;
  }
}
