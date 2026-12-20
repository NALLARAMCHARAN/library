import 'package:sqflite/sqflite.dart';
import '../core/utils/helpers.dart';
import '../database/database_helper.dart';
import '../models/models.dart';

class BookRepository {
  Future<Database> get _db => DatabaseHelper.instance.db;

  Future<List<Book>> list({
    String q = '',
    String category = 'All',
    String classLevel = 'All',
    String availability = 'All',
    bool asc = true,
    int? limit,
    bool newestFirst = false,
  }) async {
    final db = await _db;
    final w = <String>[];
    final a = <Object?>[];
    if (q.trim().isNotEmpty) {
      final like = '%${q.trim()}%';
      w.add('(title LIKE ? OR author LIKE ? OR isbn LIKE ? OR book_code LIKE ? OR subject LIKE ?)');
      a.addAll([like, like, like, like, like]);
    }
    if (category != 'All') {
      w.add('category = ?');
      a.add(category);
    }
    if (classLevel != 'All') {
      w.add("(class_level = ? OR class_level = 'All Classes')");
      a.add(classLevel);
    }
    if (availability == 'Available') w.add('available_copies > 0');
    if (availability == 'Issued') w.add('available_copies < total_copies');
    if (availability == 'Unavailable') w.add('available_copies = 0');
    final order = newestFirst ? 'id DESC' : 'title COLLATE NOCASE ${asc ? 'ASC' : 'DESC'}';
    final rows = await db.query('books',
        where: w.isEmpty ? null : w.join(' AND '),
        whereArgs: a,
        orderBy: order,
        limit: limit);
    return rows.map(Book.fromMap).toList();
  }

  Future<Book?> get(int id) async {
    final db = await _db;
    final r = await db.query('books', where: 'id = ?', whereArgs: [id], limit: 1);
    return r.isEmpty ? null : Book.fromMap(r.first);
  }

  Future<Book?> getByCode(String code) async {
    final db = await _db;
    final r = await db.query('books',
        where: 'UPPER(book_code) = ?', whereArgs: [code.trim().toUpperCase()], limit: 1);
    return r.isEmpty ? null : Book.fromMap(r.first);
  }

  Future<String> nextCode() async {
    final db = await _db;
    final r = await db.rawQuery('SELECT COALESCE(MAX(id),0)+1 AS n FROM books');
    var n = (r.first['n'] as num).toInt();
    while (await getByCode('BK${n.toString().padLeft(3, '0')}') != null) {
      n++;
    }
    return 'BK${n.toString().padLeft(3, '0')}';
  }

  Future<int> add(Book b) async {
    final db = await _db;
    if (await getByCode(b.bookCode) != null) {
      throw AppException('Book code ${b.bookCode} already exists');
    }
    return db.insert('books', b.toMap());
  }

  Future<void> update(Book b) async {
    final db = await _db;
    final old = await get(b.id!);
    if (old == null) throw AppException('Book not found');
    final dup = await db.query('books',
        where: 'UPPER(book_code) = ? AND id != ?',
        whereArgs: [b.bookCode.toUpperCase(), b.id]);
    if (dup.isNotEmpty) throw AppException('Book code ${b.bookCode} already exists');
    final issued = old.totalCopies - old.availableCopies;
    if (b.totalCopies < issued) {
      throw AppException('Total copies cannot be less than the $issued copies currently issued');
    }
    final map = b.toMap()
      ..['available_copies'] = b.totalCopies - issued
      ..['created_at'] = old.createdAt;
    await db.update('books', map, where: 'id = ?', whereArgs: [b.id]);
  }

  Future<void> delete(int id) async {
    final db = await _db;
    final r = await db.rawQuery(
        "SELECT COUNT(*) c FROM loans WHERE book_id = ? AND status = 'ISSUED'", [id]);
    if ((r.first['c'] as num) > 0) {
      throw AppException('This book has active loans and cannot be deleted');
    }
    await db.delete('books', where: 'id = ?', whereArgs: [id]);
  }
}
