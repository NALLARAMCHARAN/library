import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/core.dart';

class StudentFormScreen extends StatefulWidget {
  final Student? student;
  const StudentFormScreen({super.key, this.student});
  @override
  State<StudentFormScreen> createState() => _StudentFormScreenState();
}

class _StudentFormScreenState extends State<StudentFormScreen> {
  final _form = GlobalKey<FormState>();
  final _adm = TextEditingController();
  final _roll = TextEditingController();
  final _name = TextEditingController();
  final _father = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  String _class = '8';
  String _section = 'A';
  String _gender = '';
  DateTime? _dob;
  bool _busy = false;

  bool get _editing => widget.student != null;

  @override
  void initState() {
    super.initState();
    final s = widget.student;
    if (s != null) {
      _adm.text = s.admissionNumber;
      _roll.text = s.rollNumber;
      _name.text = s.name;
      _father.text = s.fatherName;
      _phone.text = s.parentPhone;
      _address.text = s.address;
      _class = AppConst.classes.contains(s.className) ? s.className : _class;
      _section = AppConst.sections.contains(s.section) ? s.section : _section;
      _gender = s.gender;
      _dob = DateTime.tryParse(s.dob);
    }
  }

  @override
  void dispose() {
    for (final c in [_adm, _roll, _name, _father, _phone, _address]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDob() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _dob ?? DateTime(DateTime.now().year - 12),
      firstDate: DateTime(DateTime.now().year - 25),
      lastDate: DateTime.now(),
    );
    if (d != null) setState(() => _dob = d);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final s = Student(
        id: widget.student?.id,
        admissionNumber: _adm.text.trim().toUpperCase(),
        rollNumber: _roll.text.trim(),
        name: _name.text.trim(),
        className: _class,
        section: _section,
        gender: _gender,
        dob: _dob == null ? '' : sqlDay(_dob!),
        fatherName: _father.text.trim(),
        parentPhone: _phone.text.trim(),
        address: _address.text.trim(),
        createdAt: widget.student?.createdAt ?? '',
      );
      if (_editing) {
        await StudentRepository().update(s);
      } else {
        await StudentRepository().add(s);
      }
      if (!mounted) return;
      context.read<AppState>().dataChanged();
      showMsg(
          context,
          _editing
              ? 'Student details updated'
              : 'Student admitted. Login: ${s.admissionNumber.toLowerCase()} / ${AppConst.defaultStudentPassword}');
      Navigator.pop(context);
    } on AppException catch (e) {
      if (mounted) showMsg(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _f(TextEditingController c, String label,
          {String? Function(String?)? v, TextInputType? type, int lines = 1, bool caps = false}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextFormField(
          controller: c,
          keyboardType: type,
          maxLines: lines,
          textCapitalization: caps ? TextCapitalization.characters : TextCapitalization.words,
          decoration: inputDec(label),
          validator: v,
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Edit Student' : 'New Admission')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          _f(_adm, 'Admission number', v: (v) => Validators.required(v, 'Admission number'), caps: true),
          _f(_name, 'Student name', v: (v) => Validators.required(v, 'Student name')),
          Row(children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: DropdownButtonFormField<String>(
                  value: _class,
                  decoration: inputDec('Class'),
                  items: [for (final c in AppConst.classes) DropdownMenuItem(value: c, child: Text('Class $c'))],
                  onChanged: (v) => setState(() => _class = v ?? _class),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: DropdownButtonFormField<String>(
                  value: _section,
                  decoration: inputDec('Section'),
                  items: [for (final c in AppConst.sections) DropdownMenuItem(value: c, child: Text(c))],
                  onChanged: (v) => setState(() => _section = v ?? _section),
                ),
              ),
            ),
          ]),
          _f(_roll, 'Roll number', v: (v) => Validators.positiveInt(v, label: 'Roll number'), type: TextInputType.number),
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: DropdownButtonFormField<String>(
              value: _gender,
              decoration: inputDec('Gender (optional)'),
              items: const [
                DropdownMenuItem(value: '', child: Text('Not specified')),
                DropdownMenuItem(value: 'Male', child: Text('Male')),
                DropdownMenuItem(value: 'Female', child: Text('Female')),
              ],
              onChanged: (v) => setState(() => _gender = v ?? ''),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: InkWell(
              onTap: _pickDob,
              child: InputDecorator(
                decoration: inputDec('Date of birth (optional)', icon: Icons.cake_outlined),
                child: Text(_dob == null ? 'Select date' : DateFormat('dd MMM yyyy').format(_dob!)),
              ),
            ),
          ),
          _f(_father, 'Father / Guardian name', v: (v) => Validators.required(v, 'Father / Guardian name')),
          _f(_phone, 'Parent phone number', v: Validators.phone, type: TextInputType.phone),
          _f(_address, 'Address (optional)', lines: 2),
          if (!_editing)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(
                'A student login is created automatically: username = admission number, password = ${AppConst.defaultStudentPassword}.',
                style: TextStyle(color: Theme.of(context).hintColor, fontSize: 12),
              ),
            ),
          SizedBox(
            height: 50,
            child: FilledButton.icon(
              onPressed: _busy ? null : _save,
              icon: const Icon(Icons.save),
              label: Text(_editing ? 'Save changes' : 'Admit student'),
            ),
          ),
        ]),
      ),
    );
  }
}
