import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/core.dart';

class LibrariansScreen extends StatelessWidget {
  const LibrariansScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Librarians')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => go(context, const LibrarianFormScreen()),
        icon: const Icon(Icons.person_add_alt),
        label: const Text('Add Librarian'),
      ),
      body: DataBuilder<List<Librarian>>(
        load: () => LibrarianRepository().list(),
        builder: (context, list) {
          if (list.isEmpty) {
            return const EmptyState(icon: Icons.badge_outlined, title: 'No librarians', subtitle: 'Add a librarian account.');
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
            itemCount: list.length,
            itemBuilder: (_, i) {
              final l = list[i];
              return AppCard(
                onTap: () => go(context, LibrarianFormScreen(librarian: l)),
                child: Row(children: [
                  const CircleAvatar(backgroundColor: AppColors.softBlue, child: Icon(Icons.badge, color: AppColors.navy)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(l.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      Text('${l.employeeId} • @${l.username}', style: TextStyle(color: Theme.of(context).hintColor)),
                      const SizedBox(height: 4),
                      Text(l.isActive ? 'Active' : 'Deactivated',
                          style: TextStyle(color: l.isActive ? AppColors.success : AppColors.error, fontWeight: FontWeight.w600, fontSize: 12)),
                    ]),
                  ),
                  Switch(
                    value: l.isActive,
                    onChanged: (v) async {
                      await LibrarianRepository().setActive(l.userId!, v);
                      if (context.mounted) context.read<AppState>().dataChanged();
                    },
                  ),
                ]),
              );
            },
          );
        },
      ),
    );
  }
}

class LibrarianFormScreen extends StatefulWidget {
  final Librarian? librarian;
  const LibrarianFormScreen({super.key, this.librarian});
  @override
  State<LibrarianFormScreen> createState() => _LibrarianFormScreenState();
}

class _LibrarianFormScreenState extends State<LibrarianFormScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _emp = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _user = TextEditingController();
  final _pass = TextEditingController();
  bool _busy = false;
  bool get _editing => widget.librarian != null;

  @override
  void initState() {
    super.initState();
    final l = widget.librarian;
    if (l != null) {
      _name.text = l.name;
      _emp.text = l.employeeId;
      _email.text = l.email;
      _phone.text = l.phone;
      _user.text = l.username;
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _emp, _email, _phone, _user, _pass]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final l = Librarian(
        id: widget.librarian?.id,
        userId: widget.librarian?.userId,
        employeeId: _emp.text.trim().toUpperCase(),
        name: _name.text.trim(),
        email: _email.text.trim(),
        phone: _phone.text.trim(),
      );
      final repo = LibrarianRepository();
      if (_editing) {
        await repo.update(l, newPassword: _pass.text);
      } else {
        await repo.add(l, _user.text, _pass.text);
      }
      if (!mounted) return;
      context.read<AppState>().dataChanged();
      showMsg(context, _editing ? 'Librarian updated' : 'Librarian added');
      Navigator.pop(context);
    } on AppException catch (e) {
      if (mounted) showMsg(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _f(TextEditingController c, String label, {String? Function(String?)? v, TextInputType? type, bool enabled = true, bool obscure = false}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextFormField(controller: c, keyboardType: type, enabled: enabled, obscureText: obscure, decoration: inputDec(label), validator: v),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Edit Librarian' : 'Add Librarian'),
        actions: [
          if (_editing)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: AppColors.error),
              onPressed: () async {
                final ok = await confirmDialog(context,
                    title: 'Delete librarian', message: 'Delete ${widget.librarian!.name}\'s account?', confirmLabel: 'Delete', danger: true);
                if (!ok || !context.mounted) return;
                await LibrarianRepository().delete(widget.librarian!);
                if (!context.mounted) return;
                context.read<AppState>().dataChanged();
                Navigator.pop(context);
                showMsg(context, 'Librarian deleted');
              },
            ),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          _f(_name, 'Full name', v: (v) => Validators.required(v, 'Full name')),
          _f(_emp, 'Staff ID', v: (v) => Validators.required(v, 'Staff ID')),
          _f(_email, 'Email (optional)', v: Validators.emailOptional, type: TextInputType.emailAddress),
          _f(_phone, 'Phone number', v: Validators.phone, type: TextInputType.phone),
          _f(_user, 'Username', v: (v) => Validators.required(v, 'Username'), enabled: !_editing),
          _f(_pass, _editing ? 'New password (leave blank to keep)' : 'Password', obscure: true,
              v: (v) {
                if (_editing && (v == null || v.isEmpty)) return null;
                if (v == null || v.length < 6) return 'Password must be at least 6 characters';
                return null;
              }),
          SizedBox(
            height: 50,
            child: FilledButton.icon(
              onPressed: _busy ? null : _save,
              icon: const Icon(Icons.save),
              label: Text(_editing ? 'Save changes' : 'Add librarian'),
            ),
          ),
        ]),
      ),
    );
  }
}
