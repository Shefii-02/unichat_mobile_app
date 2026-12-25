import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unichat_mobile_app/core/constants/app_colors.dart';
import 'package:unichat_mobile_app/features/settings/presentation/pages/settings_page.dart';
import 'package:unichat_mobile_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:unichat_mobile_app/features/sticky/sticky_overlay.dart';
import 'package:unichat_mobile_app/features/workspace/workspace_provider.dart';
import 'package:unichat_mobile_app/features/workspace_home/sales_home_prefs.dart';

/// Profile → Display: everything about how the app looks and what floats over it. All of it is per device.
class DisplayPage extends ConsumerWidget {
  const DisplayPage({super.key});

  Widget _section(String title, List<Widget> tiles) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textLight, letterSpacing: 0.8)),
          ),
          ...tiles,
          const Divider(height: 1),
        ],
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sales = workspacesFor(ref.watch(authProvider).value).any((w) => w.key == 'sales');
    return Scaffold(
      appBar: AppBar(title: const Text('Display')),
      body: ListView(children: [
        _section('Appearance', const [ThemeTile(), EdgeToEdgeTile()]),
        if (sales) _section('Sales team', const [_StatStyleTile(), _SalesTabsTile()]),
        _section('Floating buttons', const [_NotesTile(), _TodoTile()]),
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text('These settings apply to this phone only.', style: TextStyle(fontSize: 11.5, color: AppColors.textLight)),
        ),
      ]),
    );
  }
}

/// The floating sticky-notes circle — on or off by itself.
class _NotesTile extends ConsumerWidget {
  const _NotesTile();
  @override
  Widget build(BuildContext context, WidgetRef ref) => SwitchListTile(
        secondary: const Icon(Icons.sticky_note_2_outlined, color: AppColors.textSecondary, size: 22),
        title: const Text('Sticky notes', style: TextStyle(fontSize: 14)),
        subtitle: const Text('Show the floating sticky-notes button.', style: TextStyle(fontSize: 11.5, color: AppColors.textLight)),
        value: ref.watch(stickyNotesEnabledProvider),
        activeThumbColor: AppColors.primary,
        onChanged: (v) => ref.read(stickyNotesEnabledProvider.notifier).set(v),
      );
}

/// The floating to-do circle — on or off by itself.
class _TodoTile extends ConsumerWidget {
  const _TodoTile();
  @override
  Widget build(BuildContext context, WidgetRef ref) => SwitchListTile(
        secondary: const Icon(Icons.checklist_rounded, color: AppColors.textSecondary, size: 22),
        title: const Text('To-do list', style: TextStyle(fontSize: 14)),
        subtitle: const Text('Show the floating to-do button.', style: TextStyle(fontSize: 11.5, color: AppColors.textLight)),
        value: ref.watch(stickyTodoEnabledProvider),
        activeThumbColor: AppColors.primary,
        onChanged: (v) => ref.read(stickyTodoEnabledProvider.notifier).set(v),
      );
}

/// Stat cards on the Sales home: just the number with its title (default), or number / number with the description underneath.
class _StatStyleTile extends ConsumerWidget {
  const _StatStyleTile();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style = ref.watch(salesStatStyleProvider);
    return ListTile(
      leading: const Icon(Icons.dashboard_customize_outlined, color: AppColors.textSecondary, size: 22),
      title: const Text('Stat cards', style: TextStyle(fontSize: 14)),
      subtitle: Text(style == 'detail' ? 'Number / number with a description' : 'Number with title only', style: const TextStyle(fontSize: 11.5, color: AppColors.textLight)),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () async {
        final v = await showDialog<String>(
          context: context,
          builder: (ctx) => SimpleDialog(title: const Text('Stat card style'), children: [
            for (final o in const [('title', 'Number with title only', 'e.g. 24 · My leads (active leads, closed not counted)'), ('detail', 'Number / number with description', 'e.g. 24/310 · active / total')])
              ListTile(
                title: Text(o.$2, style: const TextStyle(fontSize: 14)),
                subtitle: Text(o.$3, style: const TextStyle(fontSize: 11.5)),
                trailing: style == o.$1 ? const Icon(Icons.check_rounded, color: AppColors.primary) : null,
                onTap: () => Navigator.pop(ctx, o.$1),
              ),
          ]),
        );
        if (v != null) ref.read(salesStatStyleProvider.notifier).set(v);
      },
    );
  }
}

class _SalesTabsTile extends ConsumerWidget {
  const _SalesTabsTile();
  @override
  Widget build(BuildContext context, WidgetRef ref) => ListTile(
        leading: const Icon(Icons.tab_rounded, color: AppColors.textSecondary, size: 22),
        title: const Text('Home tabs', style: TextStyle(fontSize: 14)),
        subtitle: Text(ref.watch(salesTabsProvider).map(salesTabLabel).join(' · '), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: AppColors.textLight)),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SalesTabsPage())),
      );
}

/// Pick which tabs the Sales home shows under the stat cards and drag them into order.
class SalesTabsPage extends ConsumerStatefulWidget {
  const SalesTabsPage({super.key});
  @override
  ConsumerState<SalesTabsPage> createState() => _SalesTabsPageState();
}

class _SalesTabsPageState extends ConsumerState<SalesTabsPage> {
  late List<String> _order; // every tab: the switched-on ones first, in their order
  late Set<String> _on;

  @override
  void initState() {
    super.initState();
    final on = ref.read(salesTabsProvider);
    _on = on.toSet();
    _order = [...on, ...salesTabCatalog.map((t) => t.$1).where((k) => !_on.contains(k))];
  }

  void _save() => ref.read(salesTabsProvider.notifier).set(_order.where(_on.contains).toList());

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Home tabs'), actions: [
          TextButton(onPressed: () => setState(() {
                _on = salesTabDefaults.toSet();
                _order = [...salesTabDefaults, ...salesTabCatalog.map((t) => t.$1).where((k) => !_on.contains(k))];
                _save();
              }), child: const Text('Reset')),
        ]),
        body: Column(children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Text('Tick the tabs you want on the Sales home and drag the handle to set their order. The first ticked tab opens by default.', style: TextStyle(fontSize: 12, color: AppColors.textLight)),
          ),
          Expanded(
            child: ReorderableListView.builder(
              itemCount: _order.length,
              onReorder: (a, b) => setState(() {
                if (b > a) b--;
                _order.insert(b, _order.removeAt(a));
                _save();
              }),
              itemBuilder: (_, i) {
                final k = _order[i];
                return CheckboxListTile(
                  key: ValueKey(k),
                  value: _on.contains(k),
                  activeColor: AppColors.primary,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(salesTabLabel(k), style: const TextStyle(fontSize: 14)),
                  subtitle: k == 'todo' || k == 'notes' ? const Text('Opens its own page', style: TextStyle(fontSize: 11.5)) : null,
                  secondary: ReorderableDragStartListener(index: i, child: const Icon(Icons.drag_handle_rounded)),
                  onChanged: (v) => setState(() {
                    if (v == true) {
                      _on.add(k);
                    } else if (_on.length > 1) {
                      _on.remove(k);
                    }
                    _save();
                  }),
                );
              },
            ),
          ),
        ]),
      );
}
