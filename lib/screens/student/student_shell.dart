import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/core.dart';
import '../books/books_screen.dart';
import '../fines/fines_screen.dart';
import '../settings/settings_screen.dart';
import '../transactions/loan_actions.dart';

class StudentShell extends StatefulWidget {
  const StudentShell({super.key});
  @override
  State<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends State<StudentShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppState>().user!;
    final sid = user.studentId;
    if (sid == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Student')),
        body: const EmptyState(icon: Icons.person_off_outlined, title: 'No student profile linked to this account'),
      );
    }
    final pages = <Widget>[
      _StudentHome(studentId: sid, onTab: (i) => setState(() => _index = i)),
      const BooksScreen(),
      _MyLoans(studentId: sid),
      _Profile(studentId: sid),
    ];
    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book), label: 'Books'),
          NavigationDestination(icon: Icon(Icons.bookmarks_outlined), selectedIcon: Icon(Icons.bookmarks), label: 'My Books'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

class _HomeData {
  final Student? student;
  final Map<String, num> stats;
  final List<Loan> current;
  _HomeData(this.student, this.stats, this.current);
}

class _StudentHome extends StatelessWidget {
  final int studentId;
  final ValueChanged<int> onTab;
  const _StudentHome({required this.studentId, required this.onTab});

  Future<_HomeData> _load() async {
    final r = LoanRepository();
    final loans = await r.list(studentId: studentId, status: 'ACTIVE');
    loans.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return _HomeData(await StudentRepository().get(studentId), await r.studentStats(studentId), loans);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const SchoolTitle()),
      body: DataBuilder<_HomeData>(
        load: _load,
        builder: (context, d) {
          final s = d.student;
          String n(String k) => d.stats[k]!.toInt().toString();
          return ListView(padding: const EdgeInsets.all(16), children: [
            SchoolBanner(
              welcomeName: s?.name ?? 'Student',
              roleLabel: s == null ? 'Student' : '${s.classLabel} • Adm. No: ${s.admissionNumber}',
            ),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.9,
              children: [
                StatCard(icon: Icons.auto_stories, label: 'Total Borrowed', value: n('total'), color: AppColors.navy),
                StatCard(icon: Icons.bookmark_added_outlined, label: 'Currently Borrowed', value: n('current'), color: AppColors.teal),
                StatCard(icon: Icons.assignment_turned_in_outlined, label: 'Returned', value: n('returned'), color: AppColors.success),
                StatCard(icon: Icons.warning_amber_rounded, label: 'Overdue', value: n('overdue'), color: AppColors.warning),
              ],
            ),
            const SizedBox(height: 12),
            StatCard(icon: Icons.payments_outlined, label: 'Outstanding Fines', value: fmtMoney(d.stats['fines']!), color: AppColors.error, onTap: () => onTab(2)),
            SectionHeader('Due dates', trailing: TextButton(onPressed: () => onTab(2), child: const Text('My books'))),
            if (d.current.isEmpty)
              const AppCard(child: EmptyState(icon: Icons.celebration_outlined, title: 'No books due', subtitle: 'Browse the catalogue to find your next read.'))
            else
              ...d.current.map((l) => LoanTile(loan: l, onTap: () => showLoanDetails(context, l))),
          ]);
        },
      ),
    );
  }
}

class _MyLoans extends StatelessWidget {
  final int studentId;
  const _MyLoans({required this.studentId});

  Widget _list(String status, String emptyTitle) => DataBuilder<List<Loan>>(
        load: () => LoanRepository().list(studentId: studentId, status: status),
        builder: (context, list) {
          if (list.isEmpty) return EmptyState(icon: Icons.bookmarks_outlined, title: emptyTitle);
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            itemBuilder: (_, i) => LoanTile(loan: list[i], onTap: () => showLoanDetails(context, list[i])),
          );
        },
      );

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My Books'),
          bottom: const TabBar(tabs: [Tab(text: 'Current'), Tab(text: 'History'), Tab(text: 'Fines')]),
        ),
        body: TabBarView(children: [
          _list('ACTIVE', 'You have no borrowed books'),
          _list('RETURNED', 'No borrowing history yet'),
          FinesScreen(studentId: studentId, embedded: true),
        ]),
      ),
    );
  }
}

class _Profile extends StatelessWidget {
  final int studentId;
  const _Profile({required this.studentId});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('My Profile')),
      body: DataBuilder<Student?>(
        load: () => StudentRepository().get(studentId),
        builder: (context, s) {
          return ListView(padding: const EdgeInsets.all(16), children: [
            if (s != null)
              AppCard(
                child: Column(children: [
                  CircleAvatar(
                    radius: 34,
                    backgroundColor: AppColors.softBlue,
                    child: Text(s.name[0].toUpperCase(), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.navy)),
                  ),
                  const SizedBox(height: 10),
                  Text(s.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                  Text('Adm. No: ${s.admissionNumber}', style: const TextStyle(color: AppColors.teal, fontWeight: FontWeight.w600)),
                  const Divider(height: 28),
                  InfoRow('Class / Section', s.classLabel),
                  InfoRow('Roll number', s.rollNumber),
                  InfoRow('Father / Guardian', s.fatherName),
                  InfoRow('Date of birth', fmtDate(s.dob)),
                  InfoRow('Address', s.address),
                ]),
              ),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              onTap: () => go(context, const SettingsScreen()),
              child: const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.settings_outlined),
                title: Text('Settings', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('Dark mode and password'),
                trailing: Icon(Icons.chevron_right),
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => doLogout(context, state),
              icon: const Icon(Icons.logout),
              label: const Text('Log out'),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), foregroundColor: AppColors.error),
            ),
          ]);
        },
      ),
    );
  }
}
