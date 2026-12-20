import 'dart:io';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'database_migrations.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  Database? _db;

  Future<Database> get db async => _db ??= await _open();

  Future<String> get path async => join(await getDatabasesPath(), 'smart_library.db');

  Future<Database> _open() async {
    return openDatabase(
      await path,
      version: Migrations.version,
      onConfigure: (d) => d.execute('PRAGMA foreign_keys = ON'),
      onCreate: Migrations.onCreate,
      onUpgrade: Migrations.onUpgrade,
    );
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  /// Replaces the database file with [source] (used by restore).
  Future<void> replaceWith(File source) async {
    final p = await path;
    await close();
    for (final suffix in ['-wal', '-shm', '-journal']) {
      final f = File('$p$suffix');
      if (await f.exists()) await f.delete();
    }
    await source.copy(p);
  }
}
