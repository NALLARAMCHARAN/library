import 'package:sqflite/sqflite.dart';
import '../core/utils/helpers.dart';
import '../database/database_helper.dart';
import '../models/models.dart';

class AuthRepository {
  Future<Database> get _db => DatabaseHelper.instance.db;

  Future<AppUser> login(String username, String password) async {
    final db = await _db;
    final r = await db.query('users',
        where: 'LOWER(username) = ?', whereArgs: [username.trim().toLowerCase()], limit: 1);
    if (r.isEmpty || !verifyPassword(password, r.first['password_hash'] as String)) {
      throw AppException('Incorrect username or password');
    }
    final u = AppUser.fromMap(r.first);
    if (!u.isActive) {
      throw AppException('This account is deactivated. Please contact the administrator.');
    }
    return u;
  }

  Future<AppUser?> getUser(int id) async {
    final db = await _db;
    final r = await db.query('users', where: 'id = ?', whereArgs: [id], limit: 1);
    return r.isEmpty ? null : AppUser.fromMap(r.first);
  }

  Future<void> changePassword(int userId, String oldPw, String newPw) async {
    final db = await _db;
    final r = await db.query('users', where: 'id = ?', whereArgs: [userId], limit: 1);
    if (r.isEmpty) throw AppException('User not found');
    if (!verifyPassword(oldPw, r.first['password_hash'] as String)) {
      throw AppException('Current password is incorrect');
    }
    await db.update('users', {'password_hash': hashPassword(newPw)},
        where: 'id = ?', whereArgs: [userId]);
  }
}
