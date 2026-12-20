import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../core/constants/app_constants.dart';
import '../core/utils/helpers.dart';
import '../database/database_helper.dart';

class BackupService {
  static Future<File> backup() async {
    final dbPath = await DatabaseHelper.instance.path;
    await DatabaseHelper.instance.db; // make sure it exists
    await DatabaseHelper.instance.close(); // flush everything to the file
    final dir = Directory(p.join((await getApplicationDocumentsDirectory()).path, 'backups'));
    await dir.create(recursive: true);
    final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    return File(dbPath).copy(p.join(dir.path, 'smart_library_$stamp.db'));
  }

  static Future<void> share(File f) =>
      Share.shareXFiles([XFile(f.path)], text: 'Smart Library database backup');

  /// Returns true if a database was restored.
  static Future<bool> restore() async {
    final res = await FilePicker.platform.pickFiles(type: FileType.any);
    if (res == null || res.files.single.path == null) return false;
    final src = File(res.files.single.path!);
    final head = await src.openRead(0, 15).first;
    if (String.fromCharCodes(head) != 'SQLite format 3') {
      throw AppException('This is not a valid Smart Library backup file');
    }
    await DatabaseHelper.instance.replaceWith(src);
    await DatabaseHelper.instance.db; // reopen (validates the file)
    return true;
  }

  /// Removes all demo/sample records. Keeps the administrator account.
  static Future<void> clearData() async {
    final db = await DatabaseHelper.instance.db;
    await db.transaction((txn) async {
      await txn.delete('fine_payments');
      await txn.delete('loans');
      await txn.delete('books');
      await txn.delete('librarians');
      await txn.delete('students');
      await txn.delete('users', where: 'role != ?', whereArgs: [AppConst.roleAdmin]);
    });
  }
}
