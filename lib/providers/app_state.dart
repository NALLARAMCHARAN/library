import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/utils/helpers.dart';
import '../database/database_helper.dart';
import '../models/models.dart';
import '../repositories/auth_repository.dart';

class AppState extends ChangeNotifier {
  AppUser? user;
  ThemeMode themeMode = ThemeMode.light;
  bool ready = false;
  int dataVersion = 0;
  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    themeMode = (_prefs!.getBool('dark_mode') ?? false) ? ThemeMode.dark : ThemeMode.light;
    try {
      final rid = _prefs!.getInt('remember_user_id');
      if (rid != null) {
        final u = await AuthRepository().getUser(rid);
        if (u != null && u.isActive) user = u;
      } else {
        await DatabaseHelper.instance.db; // create + seed on first launch
      }
    } catch (_) {
      user = null;
    }
    await Future.delayed(const Duration(milliseconds: 1400));
    ready = true;
    notifyListeners();
  }

  Future<void> login(String username, String password, bool remember) async {
    final u = await AuthRepository().login(username, password);
    user = u;
    if (remember) {
      await _prefs?.setInt('remember_user_id', u.id);
    } else {
      await _prefs?.remove('remember_user_id');
    }
    notifyListeners();
  }

  Future<void> logout() async {
    user = null;
    await _prefs?.remove('remember_user_id');
    notifyListeners();
  }

  Future<void> setDark(bool v) async {
    themeMode = v ? ThemeMode.dark : ThemeMode.light;
    await _prefs?.setBool('dark_mode', v);
    notifyListeners();
  }

  /// Call after any database write so visible screens reload.
  void dataChanged() {
    dataVersion++;
    notifyListeners();
  }
}

/// Pops to the root route, then signs out.
Future<void> doLogout(BuildContext context, AppState state) async {
  final ok = await confirmDialog(context,
      title: 'Log out', message: 'Do you want to log out?', confirmLabel: 'Log out');
  if (!ok || !context.mounted) return;
  Navigator.of(context).popUntil((r) => r.isFirst);
  await state.logout();
}
