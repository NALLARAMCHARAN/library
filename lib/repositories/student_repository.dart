import 'package:sqflite/sqflite.dart';
import '../core/constants/app_constants.dart';
import '../core/utils/helpers.dart';
import '../database/database_helper.dart';
import '../models/models.dart';

class StudentRepository {
  Future<Database> get _db => DatabaseHelper.instance.db;

  /// [className] / [section] are optional filters ('All' or null = no filter).
  Future<List<Student>> list({String q = '', String? className, String? section}) async {
    final db = await _db;
    final w = <String>[];
    final a = <Object?>[];
    if (q.trim().isNotEmpty) {
      final like = '%${q.trim()}%';
      w.add('(name LIKE ? OR admission_number LIKE ? OR roll_number LIKE ? OR father_name LIKE ?)');
      a.addAll([like, like, like, like]);
    }
    if (className != null && className != 'All') {
      w.add('class_name = ?');
      a.add(className);
    }
    if (section != null && section != 'All') {
      w.add('section = ?');
      a.add(section);
    }
    final rows = await db.query('students',
        where: w.isEmpty ? null : w.join(' AND '),
        whereArgs: a,
        orderBy: 'CAST(class_name AS INTEGER), section, CAST(roll_number AS INTEGER), name COLLATE NOCASE');
    return rows.map(Student.fromMap).toList();
  }

  Future<Student?> get(int id) async {
    final db = await _db;
    final r = await db.query('students', where: 'id = ?', whereArgs: [id], limit: 1);
    return r.isEmpty ? null : Student.fromMap(r.first);
  }

  Future<void> _checkDuplicates(DatabaseExecutor db, Student s) async {
    final dup = await db.query('students',
        where: 'UPPER(admission_number) = ? AND id != ?',
        whereArgs: [s.admissionNumber.toUpperCase(), s.id ?? -1]);
    if (dup.isNotEmpty) {
      throw AppException('Admission number ${s.admissionNumber} already exists');
    }
    final roll = await db.query('students',
        where: 'class_name = ? AND section = ? AND roll_number = ? AND id != ?',
        whereArgs: [s.className, s.section, s.rollNumber, s.id ?? -1]);
    if (roll.isNotEmpty) {
      throw AppException('Roll number ${s.rollNumber} is already taken in ${s.classLabel}');
    }
  }

  /// Admits a student and creates a login (username = admission number,
  /// default password = Student@123).
  Future<int> add(Student s) async {
    final db = await _db;
    return db.transaction((txn) async {
      await _checkDuplicates(txn, s);
      final id = await txn.insert('students', s.toMap());
      final uname = s.admissionNumber.toLowerCase();
      final exists = await txn.query('users', where: 'LOWER(username) = ?', whereArgs: [uname]);
      if (exists.isEmpty) {
        await txn.insert('users', {
          'username': uname,
          'password_hash': hashPassword(AppConst.defaultStudentPassword),
          'full_name': s.name,
          'role': AppConst.roleStudent,
          'student_id': id,
          'is_active': 1,
          'created_at': sqlDateTime(DateTime.now()),
        });
      }
      return id;
    });
  }

  Future<void> update(Student s) async {
    final db = await _db;
    await db.transaction((txn) async {
      await _checkDuplicates(txn, s);
      final old = await txn.query('students', where: 'id = ?', whereArgs: [s.id]);
      final map = s.toMap();
      if (old.isNotEmpty) map['created_at'] = old.first['created_at'];
      await txn.update('students', map, where: 'id = ?', whereArgs: [s.id]);
      await txn.update('users', {'full_name': s.name}, where: 'student_id = ?', whereArgs: [s.id]);
    });
  }

  Future<void> delete(int id) async {
    final db = await _db;
    final r = await db.rawQuery(
        "SELECT COUNT(*) c FROM loans WHERE student_id = ? AND status = 'ISSUED'", [id]);
    if ((r.first['c'] as num) > 0) {
      throw AppException('This student still has borrowed books. Return them before deleting.');
    }
    await db.delete('students', where: 'id = ?', whereArgs: [id]);
  }
}
