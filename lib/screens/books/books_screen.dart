import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/core.dart';
import 'book_detail_screen.dart';
import 'book_form_screen.dart';

class BooksScreen extends StatefulWidget {
  const BooksScreen({super.key});
  @override
  State<BooksScreen> createState() => _BooksScreenState();
}

class _BooksScreenState extends State<BooksScreen> {
  String _q = '';
  String _cat = 'All';
  String _class = 'All';
  String _avail = 'All';
  bool _asc = true;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppState>().user!;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Books'),
        actions: [
          IconButton(
            tooltip: _asc ? 'Sorted A–Z' : 'Sorted Z–A',
            icon: Icon(_asc ? Icons.arrow_downward : Icons.arrow_upward),
            onPressed: () => setState(() => _asc = !_asc),
          ),
        ],
      ),
      floatingActionButton: user.canManage
          ? FloatingActionButton.extended(
              onPressed: () => go(context, const BookFormScreen()),
              icon: const Icon(Icons.add),
              label: const Text('Add Book'),
            )
          : null,
      body: Column(children: [
        SearchBox(hint: 'Search title, author, subject or code', onChanged: (v) => setState(() => _q = v)),
        SizedBox(
          height: 44,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
            for (final a in ['All', 'Available', 'Issued', 'Unavailable'])
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoiceChip(label: Text(a), selected: _avail == a, onSelected: (_) => setState(() => _avail = a)),
              ),
            const SizedBox(width: 8),
            PopupMenuButton<String>(
              onSelected: (v) => setState(() => _cat = v),
              itemBuilder: (_) => [for (final c in ['All', ...AppConst.categories]) PopupMenuItem(value: c, child: Text(c))],
              child: Chip(
                avatar: const Icon(Icons.category_outlined, size: 18),
                label: Text(_cat == 'All' ? 'Book type' : _cat),
              ),
            ),
            const SizedBox(width: 8),
            PopupMenuButton<String>(
              onSelected: (v) => setState(() => _class = v),
              itemBuilder: (_) => [for (final c in ['All', ...AppConst.classLevels.skip(1)]) PopupMenuItem(value: c, child: Text(c == 'All' ? 'All classes' : c))],
              child: Chip(
                avatar: const Icon(Icons.school_outlined, size: 18),
                label: Text(_class == 'All' ? 'Class' : _class),
              ),
            ),
          ]),
        ),
        Expanded(
          child: DataBuilder<List<Book>>(
            depsKey: '$_q|$_cat|$_class|$_avail|$_asc',
            load: () => BookRepository().list(q: _q, category: _cat, classLevel: _class, availability: _avail, asc: _asc),
            builder: (context, books) {
              if (books.isEmpty) {
                return const EmptyState(icon: Icons.menu_book_outlined, title: 'No books found', subtitle: 'Try a different search or filter.');
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                itemCount: books.length,
                itemBuilder: (_, i) => BookTile(book: books[i], onTap: () => go(context, BookDetailScreen(bookId: books[i].id!))),
              );
            },
          ),
        ),
      ]),
    );
  }
}

class BookTile extends StatelessWidget {
  final Book book;
  final VoidCallback? onTap;
  const BookTile({super.key, required this.book, this.onTap});
  @override
  Widget build(BuildContext context) {
    final ok = book.availableCopies > 0;
    return AppCard(
      onTap: onTap,
      child: Row(children: [
        Container(
          width: 48,
          height: 62,
          decoration: BoxDecoration(color: AppColors.softBlue, borderRadius: BorderRadius.circular(10)),
          child: const Icon(Icons.menu_book, color: AppColors.navy),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(book.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 2),
            Text(book.author, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Theme.of(context).hintColor)),
            const SizedBox(height: 4),
            Text('${book.bookCode} • ${book.category} • ${book.classLevel}', style: const TextStyle(fontSize: 12, color: AppColors.teal)),
          ]),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: (ok ? AppColors.success : AppColors.error).withOpacity(0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(children: [
            Text('${book.availableCopies}/${book.totalCopies}',
                style: TextStyle(fontWeight: FontWeight.w800, color: ok ? AppColors.success : AppColors.error)),
            Text(ok ? 'available' : 'out', style: TextStyle(fontSize: 10, color: ok ? AppColors.success : AppColors.error)),
          ]),
        ),
      ]),
    );
  }
}
