import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/core.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _changePassword(BuildContext context) async {
    final form = GlobalKey<FormState>();
    final oldC = TextEditingController();
    final newC = TextEditingController();
    final confC = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change password'),
        content: Form(
          key: form,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextFormField(controller: oldC, obscureText: true, decoration: inputDec('Current password'), validator: (v) => Validators.required(v, 'Current password')),
            const SizedBox(height: 12),
            TextFormField(
              controller: newC,
              obscureText: true,
              decoration: inputDec('New password'),
              validator: (v) => (v == null || v.length < 6) ? 'At least 6 characters' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: confC,
              obscureText: true,
              decoration: inputDec('Confirm new password'),
              validator: (v) => v != newC.text ? 'Passwords do not match' : null,
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(ctx, true);
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await AuthRepository().changePassword(context.read<AppState>().user!.id, oldC.text, newC.text);
      if (context.mounted) showMsg(context, 'Password updated');
    } on AppException catch (e) {
      if (context.mounted) showMsg(context, e.message, error: true);
    }
  }

  Future<void> _backup(BuildContext context) async {
    try {
      final f = await BackupService.backup();
      if (context.mounted) showMsg(context, 'Backup saved: ${f.path}');
      await BackupService.share(f);
    } catch (e) {
      if (context.mounted) showMsg(context, 'Backup failed', error: true);
    }
  }

  Future<void> _restore(BuildContext context) async {
    final state = context.read<AppState>();
    final ok = await confirmDialog(context,
        title: 'Restore database',
        message: 'This replaces ALL current data with the selected backup and logs you out. Continue?',
        confirmLabel: 'Restore',
        danger: true);
    if (!ok || !context.mounted) return;
    try {
      final done = await BackupService.restore();
      if (!done || !context.mounted) return;
      Navigator.of(context).popUntil((r) => r.isFirst);
      await state.logout();
      state.dataChanged();
    } on AppException catch (e) {
      if (context.mounted) showMsg(context, e.message, error: true);
    } catch (_) {
      if (context.mounted) showMsg(context, 'Restore failed', error: true);
    }
  }

  Future<void> _clear(BuildContext context) async {
    final ok = await confirmDialog(context,
        title: 'Clear demo data',
        message: 'This deletes all books, students, librarians, loans and fines. Only the admin account is kept. This cannot be undone.',
        confirmLabel: 'Clear everything',
        danger: true);
    if (!ok || !context.mounted) return;
    await BackupService.clearData();
    if (context.mounted) {
      context.read<AppState>().dataChanged();
      showMsg(context, 'All demo data cleared');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.user!;
    Widget item(IconData i, String t, String s, VoidCallback onTap, {Color? color}) => AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          margin: const EdgeInsets.only(bottom: 10),
          onTap: onTap,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(i, color: color ?? AppColors.navy),
            title: Text(t, style: TextStyle(fontWeight: FontWeight.w600, color: color)),
            subtitle: Text(s),
          ),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        AppCard(
          child: Column(children: [
            InfoRow('Name', user.fullName),
            InfoRow('Username', user.username),
            InfoRow('Role', user.roleLabel),
          ]),
        ),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Dark mode', style: TextStyle(fontWeight: FontWeight.w600)),
            secondary: const Icon(Icons.dark_mode_outlined),
            value: state.themeMode == ThemeMode.dark,
            onChanged: state.setDark,
          ),
        ),
        item(Icons.lock_outline, 'Change password', 'Update your login password', () => _changePassword(context)),
        if (user.isAdmin) ...[
          const SectionHeader('Data (admin only)'),
          item(Icons.backup_outlined, 'Backup database', 'Save and share a copy of all records', () => _backup(context)),
          item(Icons.restore, 'Restore database', 'Replace data from a backup file', () => _restore(context)),
          item(Icons.delete_sweep_outlined, 'Clear demo data', 'Delete all records except the admin', () => _clear(context), color: AppColors.error),
        ],
        const SectionHeader('About'),
        const AppCard(
          child: Column(children: [
            InfoRow('School', '${AppConst.schoolFullName}, ${AppConst.schoolPlace}'),
            InfoRow('App', 'School Library'),
            InfoRow('Version', '1.0.0'),
            InfoRow('Storage', 'Local SQLite (offline)'),
            InfoRow('Late fine', '${fmtMoney(AppConst.finePerDay)} per day'),
            InfoRow('Loan period', '${AppConst.loanDays} days'),
          ]),
        ),
        OutlinedButton.icon(
          onPressed: () => doLogout(context, state),
          icon: const Icon(Icons.logout),
          label: const Text('Log out'),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), foregroundColor: AppColors.error),
        ),
      ]),
    );
  }
}
