import 'package:sqflite/sqflite.dart';
import '../core/constants/app_constants.dart';
import '../core/utils/helpers.dart';
import '../database/database_helper.dart';
import '../models/models.dart';

class LibrarianRepository {
  Future<Database> get _db => DatabaseHelper.instance.db;

  Future<List<Librarian>> list() async {
    final db = await _db;
    final rows = await db.rawQuery('''
      SELECT l.*, u.username AS username, u.is_active AS is_active
      FROM librarians l JOIN users u ON u.id = l.user_id
      ORDER BY l.name COLLATE NOCASE''');
    return rows.map(Librarian.fromMap).toList();
  }

  Future<void> add(Librarian l, String username, String password) async {
    final db = await _db;
    await db.transaction((txn) async {
      final u = await txn.query('users',
          where: 'LOWER(username) = ?', whereArgs: [username.trim().toLowerCase()]);
      if (u.isNotEmpty) throw AppException('Username already exists');
      final e = await txn.query('librarians',
          where: 'UPPER(employee_id) = ?', whereArgs: [l.employeeId.toUpperCase()]);
      if (e.isNotEmpty) throw AppException('Employee ID already exists');
      final uid = await txn.insert('users', {
        'username': username.trim().toLowerCase(),
        'password_hash': hashPassword(password),
        'full_name': l.name,
        'role': AppConst.roleLibrarian,
        'is_active': 1,
        'created_at': sqlDateTime(DateTime.now()),
      });
      await txn.insert('librarians', {
        'employee_id': l.employeeId,
        'name': l.name,
        'email': l.email,
        'phone': l.phone,
        'user_id': uid,
      });
    });
  }

  Future<void> update(Librarian l, {String? newPassword}) async {
    final db = await _db;
    await db.transaction((txn) async {
      final e = await txn.query('librarians',
          where: 'UPPER(employee_id) = ? AND id != ?',
          whereArgs: [l.employeeId.toUpperCase(), l.id]);
      if (e.isNotEmpty) throw AppException('Employee ID already exists');
      await txn.update(
          'librarians',
          {'employee_id': l.employeeId, 'name': l.name, 'email': l.email, 'phone': l.phone},
          where: 'id = ?',
          whereArgs: [l.id]);
      final userMap = <String, Object?>{'full_name': l.name};
      if (newPassword != null && newPassword.isNotEmpty) {
        userMap['password_hash'] = hashPassword(newPassword);
      }
      await txn.update('users', userMap, where: 'id = ?', whereArgs: [l.userId]);
    });
  }

  Future<void> setActive(int userId, bool active) async {
    final db = await _db;
    await db.update('users', {'is_active': active ? 1 : 0}, where: 'id = ?', whereArgs: [userId]);
  }

  Future<void> delete(Librarian l) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete('librarians', where: 'id = ?', whereArgs: [l.id]);
      await txn.delete('users', where: 'id = ? AND role = ?', whereArgs: [l.userId, AppConst.roleLibrarian]);
    });
  }
}
