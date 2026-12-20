import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/core.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _user = TextEditingController();
  final _pass = TextEditingController();
  bool _hide = true, _remember = false, _busy = false;

  @override
  void dispose() {
    _user.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await context.read<AppState>().login(_user.text, _pass.text, _remember);
    } on AppException catch (e) {
      if (mounted) showMsg(context, e.message, error: true);
    } catch (_) {
      if (mounted) showMsg(context, 'Unable to sign in. Please try again.', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _fill(String u, String p) {
    _user.text = u;
    _pass.text = p;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(24, MediaQuery.of(context).padding.top + 48, 24, 56),
            decoration: const BoxDecoration(
              color: AppColors.navy,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
            ),
            child: Column(children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), shape: BoxShape.circle),
                child: const Icon(Icons.account_balance_rounded, size: 46, color: Colors.white),
              ),
              const SizedBox(height: 16),
              const Text(AppConst.appName,
                  style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              const Text('${AppConst.schoolFullName}, ${AppConst.schoolPlace}',
                  textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 2),
              const Text(AppConst.tagline, style: TextStyle(color: Colors.white54, fontSize: 12)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: AppCard(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _form,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Library Login', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text('Sign in to continue', style: TextStyle(color: Theme.of(context).hintColor)),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _user,
                    textInputAction: TextInputAction.next,
                    decoration: inputDec('Username', icon: Icons.person_outline),
                    validator: (v) => Validators.required(v, 'Username'),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _pass,
                    obscureText: _hide,
                    onFieldSubmitted: (_) => _submit(),
                    decoration: inputDec('Password',
                        icon: Icons.lock_outline,
                        suffix: IconButton(
                          icon: Icon(_hide ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                          onPressed: () => setState(() => _hide = !_hide),
                        )),
                    validator: (v) => Validators.required(v, 'Password'),
                  ),
                  const SizedBox(height: 4),
                  CheckboxListTile(
                    value: _remember,
                    onChanged: (v) => setState(() => _remember = v ?? false),
                    title: const Text('Remember login'),
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    dense: true,
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton(
                      onPressed: _busy ? null : _submit,
                      child: _busy
                          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                          : const Text('Login', style: TextStyle(fontSize: 16)),
                    ),
                  ),
                ]),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(children: [
              Text('Demo accounts — tap to fill', style: TextStyle(color: Theme.of(context).hintColor, fontSize: 12)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: [
                ActionChip(avatar: const Icon(Icons.admin_panel_settings, size: 18), label: const Text('Headmaster'), onPressed: () => _fill('admin', 'Admin@123')),
                ActionChip(avatar: const Icon(Icons.badge, size: 18), label: const Text('Librarian'), onPressed: () => _fill('librarian', 'Lib@123')),
                ActionChip(avatar: const Icon(Icons.school, size: 18), label: const Text('Student'), onPressed: () => _fill('student', 'Student@123')),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}
