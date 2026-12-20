import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/core.dart';
import 'student_detail_screen.dart';
import 'student_form_screen.dart';

class StudentsScreen extends StatefulWidget {
  const StudentsScreen({super.key});
  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  String _q = '';
  String _class = 'All';
  String _section = 'All';

  @override
  Widget build(BuildContext context) {
    context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Students')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => go(context, const StudentFormScreen()),
        icon: const Icon(Icons.person_add_alt),
        label: const Text('New Admission'),
      ),
      body: Column(children: [
        SearchBox(hint: 'Search name, admission no., roll no.', onChanged: (v) => setState(() => _q = v)),
        SizedBox(
          height: 44,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: PopupMenuButton<String>(
                onSelected: (v) => setState(() => _class = v),
                itemBuilder: (_) => [
                  for (final c in ['All', ...AppConst.classes])
                    PopupMenuItem(value: c, child: Text(c == 'All' ? 'All classes' : 'Class $c')),
                ],
                child: Chip(
                  avatar: const Icon(Icons.class_outlined, size: 18),
                  label: Text(_class == 'All' ? 'Class: All' : 'Class $_class'),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: PopupMenuButton<String>(
                onSelected: (v) => setState(() => _section = v),
                itemBuilder: (_) => [
                  for (final c in ['All', ...AppConst.sections])
                    PopupMenuItem(value: c, child: Text(c == 'All' ? 'All sections' : 'Section $c')),
                ],
                child: Chip(
                  avatar: const Icon(Icons.groups_outlined, size: 18),
                  label: Text(_section == 'All' ? 'Section: All' : 'Section $_section'),
                ),
              ),
            ),
          ]),
        ),
        Expanded(
          child: DataBuilder<List<Student>>(
            depsKey: '$_q|$_class|$_section',
            load: () => StudentRepository().list(q: _q, className: _class, section: _section),
            builder: (context, list) {
              if (list.isEmpty) {
                return const EmptyState(icon: Icons.people_outline, title: 'No students found', subtitle: 'Admit a student to get started.');
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final s = list[i];
                  return AppCard(
                    onTap: () => go(context, StudentDetailScreen(studentId: s.id!)),
                    child: Row(children: [
                      CircleAvatar(
                        backgroundColor: AppColors.softBlue,
                        child: Text(s.name.isEmpty ? '?' : s.name[0].toUpperCase(),
                            style: const TextStyle(color: AppColors.navy, fontWeight: FontWeight.w800)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(s.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                          Text('Adm: ${s.admissionNumber} • Roll ${s.rollNumber}',
                              style: TextStyle(color: Theme.of(context).hintColor, fontSize: 13)),
                        ]),
                      ),
                      Text(s.classLabel, style: const TextStyle(color: AppColors.teal, fontWeight: FontWeight.w700)),
                    ]),
                  );
                },
              );
            },
          ),
        ),
      ]),
    );
  }
}
