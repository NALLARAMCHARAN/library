import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/core.dart';

class BookFormScreen extends StatefulWidget {
  final Book? book;
  const BookFormScreen({super.key, this.book});
  @override
  State<BookFormScreen> createState() => _BookFormScreenState();
}

class _BookFormScreenState extends State<BookFormScreen> {
  final _form = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _title = TextEditingController();
  final _author = TextEditingController();
  final _publisher = TextEditingController();
  final _isbn = TextEditingController();
  final _edition = TextEditingController();
  final _year = TextEditingController();
  final _copies = TextEditingController(text: '1');
  final _shelf = TextEditingController();
  final _desc = TextEditingController();
  String _category = AppConst.categories.first;
  String _subject = AppConst.subjects.last;
  String _classLevel = AppConst.classLevels.first;
  String _language = AppConst.languages.first;
  bool _busy = false;

  bool get _editing => widget.book != null;

  @override
  void initState() {
    super.initState();
    final b = widget.book;
    if (b != null) {
      _code.text = b.bookCode;
      _title.text = b.title;
      _author.text = b.author;
      _publisher.text = b.publisher;
      _isbn.text = b.isbn;
      _edition.text = b.edition;
      _year.text = b.publicationYear == 0 ? '' : '${b.publicationYear}';
      _copies.text = '${b.totalCopies}';
      _shelf.text = b.shelfNumber;
      _desc.text = b.description;
      _category = AppConst.categories.contains(b.category) ? b.category : 'Other';
      _subject = AppConst.subjects.contains(b.subject) ? b.subject : _subject;
      _classLevel = AppConst.classLevels.contains(b.classLevel) ? b.classLevel : _classLevel;
      _language = AppConst.languages.contains(b.language) ? b.language : _language;
    } else {
      BookRepository().nextCode().then((c) {
        if (mounted) _code.text = c;
      });
    }
  }

  @override
  void dispose() {
    for (final c in [_code, _title, _author, _publisher, _isbn, _edition, _year, _copies, _shelf, _desc]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final total = int.parse(_copies.text.trim());
      final b = Book(
        id: widget.book?.id,
        bookCode: _code.text.trim().toUpperCase(),
        title: _title.text.trim(),
        author: _author.text.trim(),
        publisher: _publisher.text.trim(),
        isbn: _isbn.text.trim(),
        category: _category,
        subject: _subject,
        classLevel: _classLevel,
        language: _language,
        edition: _edition.text.trim(),
        publicationYear: int.tryParse(_year.text.trim()) ?? 0,
        totalCopies: total,
        availableCopies: widget.book?.availableCopies ?? total,
        shelfNumber: _shelf.text.trim(),
        description: _desc.text.trim(),
        createdAt: widget.book?.createdAt ?? '',
      );
      final repo = BookRepository();
      if (_editing) {
        await repo.update(b);
      } else {
        await repo.add(b);
      }
      if (!mounted) return;
      context.read<AppState>().dataChanged();
      showMsg(context, _editing ? 'Book updated' : 'Book added. QR code generated automatically.');
      Navigator.pop(context);
    } on AppException catch (e) {
      if (mounted) showMsg(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _f(TextEditingController c, String label, {String? Function(String?)? v, TextInputType? type, int lines = 1, bool enabled = true}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextFormField(controller: c, keyboardType: type, maxLines: lines, enabled: enabled, decoration: inputDec(label), validator: v),
      );

  Widget _dd(String label, String value, List<String> items, void Function(String) onSet) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: DropdownButtonFormField<String>(
          value: value,
          isExpanded: true,
          decoration: inputDec(label),
          items: [for (final c in items) DropdownMenuItem(value: c, child: Text(c))],
          onChanged: (v) => setState(() => onSet(v ?? value)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Edit Book' : 'Add Book')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          _f(_code, 'Book code (used in QR)', v: (v) => Validators.required(v, 'Book code')),
          _f(_title, 'Title', v: (v) => Validators.required(v, 'Title')),
          _f(_author, 'Author / Publisher body', v: (v) => Validators.required(v, 'Author')),
          _f(_publisher, 'Publisher'),
          _f(_isbn, 'ISBN', type: TextInputType.number),
          _dd('Book type', _category, AppConst.categories, (v) => _category = v),
          _dd('Subject', _subject, AppConst.subjects, (v) => _subject = v),
          Row(children: [
            Expanded(child: _dd('Class / level', _classLevel, AppConst.classLevels, (v) => _classLevel = v)),
            const SizedBox(width: 12),
            Expanded(child: _dd('Medium', _language, AppConst.languages, (v) => _language = v)),
          ]),
          Row(children: [
            Expanded(child: _f(_edition, 'Edition')),
            const SizedBox(width: 12),
            Expanded(child: _f(_year, 'Publication year (optional)', v: (v) => (v == null || v.trim().isEmpty) ? null : Validators.year(v), type: TextInputType.number)),
          ]),
          Row(children: [
            Expanded(child: _f(_copies, 'Total copies', v: (v) => Validators.positiveInt(v, label: 'Copies'), type: TextInputType.number)),
            const SizedBox(width: 12),
            Expanded(child: _f(_shelf, 'Shelf number')),
          ]),
          _f(_desc, 'Description', lines: 3),
          SizedBox(
            height: 50,
            child: FilledButton.icon(
              onPressed: _busy ? null : _save,
              icon: const Icon(Icons.save),
              label: Text(_editing ? 'Save changes' : 'Add book'),
            ),
          ),
        ]),
      ),
    );
  }
}
