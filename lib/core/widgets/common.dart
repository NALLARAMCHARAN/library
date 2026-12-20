import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../constants/app_constants.dart';
import '../theme/app_theme.dart';

class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets margin;
  final VoidCallback? onTap;
  final Color? color;
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin = const EdgeInsets.only(bottom: 12),
    this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: color ?? cs.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final Color color;
  final VoidCallback? onTap;
  const StatCard({super.key, required this.icon, required this.label, required this.value, required this.color, this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: color, size: 22),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
            ),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
          ]),
        ),
      ]),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const SectionHeader(this.title, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 12, 4, 10),
        child: Row(children: [
          Expanded(child: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
          if (trailing != null) trailing!,
        ]),
      );
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  const EmptyState({super.key, required this.icon, required this.title, this.subtitle});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(color: AppColors.softBlue.withOpacity(0.7), shape: BoxShape.circle),
              child: Icon(icon, size: 44, color: AppColors.teal),
            ),
            const SizedBox(height: 16),
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600), textAlign: TextAlign.center),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(subtitle!, style: TextStyle(color: Theme.of(context).hintColor), textAlign: TextAlign.center),
            ],
          ]),
        ),
      );
}

class StatusChip extends StatelessWidget {
  final String status;
  const StatusChip(this.status, {super.key});
  @override
  Widget build(BuildContext context) {
    final c = switch (status) {
      'RETURNED' || 'PAID' => AppColors.success,
      'OVERDUE' => AppColors.error,
      'PENDING' => AppColors.warning,
      _ => AppColors.teal,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: c.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
      child: Text(status, style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.w700)),
    );
  }
}

class InfoRow extends StatelessWidget {
  final String label, value;
  const InfoRow(this.label, this.value, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 112, child: Text(label, style: TextStyle(color: Theme.of(context).hintColor))),
          Expanded(child: Text(value.isEmpty ? '—' : value, style: const TextStyle(fontWeight: FontWeight.w600))),
        ]),
      );
}

InputDecoration inputDec(String label, {IconData? icon, Widget? suffix, String? hint}) => InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: icon == null ? null : Icon(icon),
      suffixIcon: suffix,
      filled: true,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
    );

class SearchBox extends StatelessWidget {
  final String hint;
  final ValueChanged<String> onChanged;
  const SearchBox({super.key, required this.hint, required this.onChanged});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: TextField(onChanged: onChanged, decoration: inputDec(hint, icon: Icons.search)),
      );
}

/// Loads data and reloads whenever [AppState.dataVersion] or [depsKey] changes.
class DataBuilder<T> extends StatefulWidget {
  final Future<T> Function() load;
  final Widget Function(BuildContext, T) builder;
  final String depsKey;
  const DataBuilder({super.key, required this.load, required this.builder, this.depsKey = ''});
  @override
  State<DataBuilder<T>> createState() => _DataBuilderState<T>();
}

class _DataBuilderState<T> extends State<DataBuilder<T>> {
  Future<T>? _future;
  int _ver = -1;
  String _key = '';

  @override
  Widget build(BuildContext context) {
    final v = Provider.of<AppState>(context).dataVersion;
    if (_future == null || v != _ver || widget.depsKey != _key) {
      _ver = v;
      _key = widget.depsKey;
      _future = widget.load();
    }
    return FutureBuilder<T>(
      future: _future,
      builder: (ctx, snap) {
        if (snap.hasError) {
          return EmptyState(icon: Icons.error_outline, title: 'Something went wrong', subtitle: '${snap.error}');
        }
        if (snap.hasData || snap.connectionState == ConnectionState.done) {
          return widget.builder(ctx, snap.data as T);
        }
        return const Center(child: CircularProgressIndicator());
      },
    );
  }
}

/// Searchable bottom-sheet picker.
Future<T?> showPicker<T>(
  BuildContext context, {
  required String title,
  required Future<List<T>> Function(String query) search,
  required String Function(T) titleOf,
  required String Function(T) subtitleOf,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (ctx) => _PickerSheet<T>(title: title, search: search, titleOf: titleOf, subtitleOf: subtitleOf),
  );
}

class _PickerSheet<T> extends StatefulWidget {
  final String title;
  final Future<List<T>> Function(String) search;
  final String Function(T) titleOf, subtitleOf;
  const _PickerSheet({required this.title, required this.search, required this.titleOf, required this.subtitleOf});
  @override
  State<_PickerSheet<T>> createState() => _PickerSheetState<T>();
}

class _PickerSheetState<T> extends State<_PickerSheet<T>> {
  late Future<List<T>> _future = widget.search('');

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.75,
        child: Column(children: [
          const SizedBox(height: 12),
          Text(widget.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          SearchBox(hint: 'Search…', onChanged: (q) => setState(() => _future = widget.search(q))),
          Expanded(
            child: FutureBuilder<List<T>>(
              future: _future,
              builder: (ctx, snap) {
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                final items = snap.data!;
                if (items.isEmpty) return const EmptyState(icon: Icons.search_off, title: 'No results found');
                return ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) => ListTile(
                    title: Text(widget.titleOf(items[i]), style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(widget.subtitleOf(items[i])),
                    onTap: () => Navigator.pop(context, items[i]),
                  ),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}

/// AppBar title: school name with the school's full name underneath.
class SchoolTitle extends StatelessWidget {
  const SchoolTitle({super.key});
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(AppConst.appName, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: 0.3)),
          Text('${AppConst.schoolFullName} • Library',
              style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor, fontWeight: FontWeight.w500)),
        ],
      );
}

/// Dignified welcome banner shown at the top of home screens.
class SchoolBanner extends StatelessWidget {
  final String welcomeName;
  final String roleLabel;
  const SchoolBanner({super.key, required this.welcomeName, required this.roleLabel});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.navy,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: AppColors.navy.withOpacity(0.25), blurRadius: 14, offset: const Offset(0, 6))],
        ),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.12), shape: BoxShape.circle),
            child: const Icon(Icons.account_balance_rounded, color: Colors.white, size: 32),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text(AppConst.appName,
                  style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800, letterSpacing: 0.4)),
              const SizedBox(height: 2),
              const Text('${AppConst.schoolFullName}, ${AppConst.schoolPlace}',
                  style: TextStyle(color: Colors.white70, fontSize: 12.5)),
              const SizedBox(height: 10),
              Container(height: 1, color: Colors.white24),
              const SizedBox(height: 8),
              Text('Welcome, $welcomeName', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
              Text(roleLabel, style: const TextStyle(color: Colors.white60, fontSize: 12)),
            ]),
          ),
        ]),
      );
}
