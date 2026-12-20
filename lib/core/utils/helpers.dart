import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../constants/app_constants.dart';
import '../theme/app_theme.dart';

class AppException implements Exception {
  final String message;
  AppException(this.message);
  @override
  String toString() => message;
}

final DateFormat _sqlDateTime = DateFormat('yyyy-MM-dd HH:mm:ss');
final DateFormat _sqlDay = DateFormat('yyyy-MM-dd');

String sqlDateTime(DateTime d) => _sqlDateTime.format(d);
String sqlDay(DateTime d) => _sqlDay.format(d);
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String fmtDate(String? s) {
  if (s == null || s.isEmpty) return '—';
  try {
    return DateFormat('dd MMM yyyy').format(DateTime.parse(s));
  } catch (_) {
    return s;
  }
}

String fmtMoney(num v) =>
    '${AppConst.currency}${v.toStringAsFixed(v == v.roundToDouble() ? 0 : 2)}';

/// Salted SHA-256. Stored as "salt$hash".
String hashPassword(String password, [String? salt]) {
  final rnd = Random.secure();
  salt ??= base64Url.encode(List<int>.generate(12, (_) => rnd.nextInt(256)));
  final h = sha256.convert(utf8.encode('$salt:$password')).toString();
  return '$salt\$$h';
}

bool verifyPassword(String password, String stored) {
  final i = stored.indexOf('\$');
  if (i < 0) return false;
  final salt = stored.substring(0, i);
  return hashPassword(password, salt) == stored;
}

class Validators {
  static String? required(String? v, [String label = 'This field']) =>
      (v == null || v.trim().isEmpty) ? '$label is required' : null;

  static String? email(String? v) {
    if (v == null || v.trim().isEmpty) return 'Email is required';
    final ok = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$').hasMatch(v.trim());
    return ok ? null : 'Enter a valid email address';
  }

  static String? emailOptional(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    return RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$').hasMatch(v.trim()) ? null : 'Enter a valid email address';
  }

  static String? phone(String? v) {
    if (v == null || v.trim().isEmpty) return 'Phone number is required';
    return RegExp(r'^[0-9]{10}$').hasMatch(v.trim())
        ? null
        : 'Enter a valid 10-digit phone number';
  }

  static String? positiveInt(String? v, {String label = 'Value', int min = 1}) {
    if (v == null || v.trim().isEmpty) return '$label is required';
    final n = int.tryParse(v.trim());
    if (n == null) return '$label must be a number';
    if (n < min) return '$label must be at least $min';
    return null;
  }

  static String? year(String? v) {
    if (v == null || v.trim().isEmpty) return 'Year is required';
    final n = int.tryParse(v.trim());
    if (n == null || n < 1500 || n > DateTime.now().year + 1) {
      return 'Enter a valid year';
    }
    return null;
  }
}

void showMsg(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: error ? AppColors.error : AppColors.success,
      behavior: SnackBarBehavior.floating,
    ));
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  bool danger = false,
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(
          style: danger ? FilledButton.styleFrom(backgroundColor: AppColors.error) : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return r ?? false;
}

Future<T?> go<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));
