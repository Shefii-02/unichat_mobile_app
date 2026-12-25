import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:unichat_mobile_app/features/modules/_shared.dart';

/// Full-screen versions of the two floating tools, for the Sales menu: Sticky notes (/sticky-notes) and To-do list (/todo).
/// Same data as the floating circles on the Home: notes are GET/POST/PUT/DELETE /sticky-notes, to-dos are the person's own open CRM tasks.

const _palette = [
  Color(0xFFFDE68A), Color(0xFFFECACA), Color(0xFFFED7AA), Color(0xFFBBF7D0), Color(0xFFBFDBFE),
  Color(0xFFDDD6FE), Color(0xFFFBCFE8), Color(0xFFE5E7EB), Color(0xFFA7F3D0), Color(0xFFFEF08A),
];

Color _hex(Object? h, [Color fallback = const Color(0xFFFDE68A)]) {
  final v = int.tryParse('${h ?? ''}'.replaceFirst('#', ''), radix: 16);
  return v == null ? fallback : Color(0xFF000000 | v);
}

String _toHex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
Color _ink(Color c) => c.computeLuminance() < 0.4 ? Colors.white : const Color(0xFF1F2937);
bool _isTrue(Object? v) => v == true || v == 1 || v == '1';

// ═════════════════════════ Sticky notes ═════════════════════════
class StickyNotesPage extends StatefulWidget {
  const StickyNotesPage({super.key});
  @override
  State<StickyNotesPage> createState() => _StickyNotesPageState();
}

class _StickyNotesPageState extends State<StickyNotesPage> {
  List<Map<String, dynamic>> _notes = [];
  Color _defaultColor = _palette.first;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await Api.raw.get('/sticky-notes');
      final d = res.data is Map ? (res.data as Map).cast<String, dynamic>() : <String, dynamic>{};
      final settings = d['settings'] is Map ? d['settings'] as Map : const {};
      if (!mounted) return;
      setState(() {
        _notes = ((d['notes'] as List?) ?? const []).whereType<Map>().map((e) => e.cast<String, dynamic>()).toList();
        _defaultColor = _hex(settings['default_color']);
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (mounted) setState(() { _error = apiErrorMessage(e); _loading = false; });
    }
  }

  Future<void> _edit(Map<String, dynamic>? note) async {
    final title = TextEditingController(text: '${note?['title'] ?? ''}');
    final body = TextEditingController(text: '${note?['content'] ?? ''}');
    var color = note == null ? _defaultColor : _hex(note['color']);
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(note == null ? 'New note' : 'Edit note', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            TextField(controller: title, maxLength: 80, decoration: const InputDecoration(labelText: 'Title (optional)', counterText: '', border: OutlineInputBorder(), isDense: true)),
            const SizedBox(height: 10),
            TextField(controller: body, minLines: 4, maxLines: 8, autofocus: note == null, decoration: const InputDecoration(labelText: 'Note', alignLabelWithHint: true, border: OutlineInputBorder())),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final c in _palette)
                GestureDetector(
                  onTap: () => set(() => color = c),
                  child: Container(width: 30, height: 30, decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: color == c ? Colors.black87 : Colors.black12, width: color == c ? 2.5 : 1))),
                ),
            ]),
            const SizedBox(height: 16),
            SizedBox(width: double.infinity, child: FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save'))),
          ]),
        ),
      ),
    );
    final t = title.text.trim(), c = body.text.trim();
    title.dispose();
    body.dispose();
    if (saved != true) return;
    try {
      if (note == null) {
        if (t.isEmpty && c.isEmpty) return;
        final res = await Api.raw.post('/sticky-notes', data: {'title': t, 'content': c, 'color': _toHex(color), 'width': 220, 'height': 160});
        final made = (res.data as Map)['note'];
        if (made is Map) {
          // the create call may ignore the text: make sure it is saved
          await Api.raw.put('/sticky-notes/${made['id']}', data: {'title': t, 'content': c, 'color': _toHex(color), 'minimized': false});
        }
      } else {
        await Api.raw.put('/sticky-notes/${note['id']}', data: {'title': t, 'content': c, 'color': _toHex(color), 'minimized': _isTrue(note['minimized'])});
      }
      await _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
    }
  }

  Future<void> _delete(Map<String, dynamic> n) async {
    if (!await confirm(context, title: 'Delete this note?', destructive: true, confirmLabel: 'Delete')) return;
    try {
      await Api.delete('/sticky-notes/${n['id']}');
      setState(() => _notes.removeWhere((x) => x['id'] == n['id']));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Sticky notes${_notes.isEmpty ? '' : ' · ${_notes.length}'}')),
      floatingActionButton: FloatingActionButton(heroTag: null, tooltip: 'New note', onPressed: () => _edit(null), child: const Icon(Icons.add_rounded)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null && _notes.isEmpty
              ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text(_error!), TextButton(onPressed: _load, child: const Text('Retry'))]))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: _notes.isEmpty
                      ? ListView(children: [
                          const SizedBox(height: 120),
                          Icon(Icons.sticky_note_2_outlined, size: 56, color: context.mutedColor),
                          const SizedBox(height: 12),
                          Center(child: Text('No notes yet. Tap + to write one.', style: TextStyle(color: context.mutedColor))),
                        ])
                      : GridView.builder(
                          padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 0.95),
                          itemCount: _notes.length,
                          itemBuilder: (_, i) {
                            final n = _notes[i];
                            final c = _hex(n['color']);
                            final ink = _ink(c);
                            final title = '${n['title'] ?? ''}'.trim();
                            return InkWell(
                              onTap: () => _edit(n),
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                                decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(10), boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 6, offset: Offset(0, 3))]),
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Row(children: [
                                    Expanded(child: Text(title.isEmpty ? 'Note' : title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w800, color: ink))),
                                    InkWell(onTap: () => _delete(n), child: Padding(padding: const EdgeInsets.all(6), child: Icon(Icons.delete_outline_rounded, size: 19, color: ink.withValues(alpha: 0.8)))),
                                  ]),
                                  Expanded(child: Padding(padding: const EdgeInsets.only(right: 8), child: Text('${n['content'] ?? ''}', overflow: TextOverflow.fade, style: TextStyle(fontSize: 13, height: 1.3, color: ink)))),
                                ]),
                              ),
                            );
                          },
                        ),
                ),
    );
  }
}

// ═════════════════════════ To-do list ═════════════════════════
class TodoPage extends StatefulWidget {
  const TodoPage({super.key});
  @override
  State<TodoPage> createState() => _TodoPageState();
}

class _TodoPageState extends State<TodoPage> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true, _adding = false, _done = false;
  int? _busy;
  String? _error;
  final _draft = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final rows = await Api.list('/crm/tasks', query: {'mine': 1, 'status': _done ? 'done' : 'open', 'exclude_type': 'followup'});
      if (mounted) setState(() { _items = rows; _error = null; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = apiErrorMessage(e); _loading = false; });
    }
  }

  Future<void> _toggle(Map<String, dynamic> t) async {
    setState(() => _busy = (t['id'] as num?)?.toInt());
    try {
      await Api.post('/crm/tasks/${t['id']}/toggle');
      if (mounted) setState(() => _items.removeWhere((x) => x['id'] == t['id']));   // it moves to the other list
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
    }
    if (mounted) setState(() => _busy = null);
  }

  Future<void> _add() async {
    final title = _draft.text.trim();
    if (title.isEmpty || _adding) return;
    setState(() => _adding = true);
    try {
      await Api.post('/crm/tasks', data: {'title': title, 'type': 'todo'});
      _draft.clear();
      if (_done) setState(() => _done = false);
      await _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
    }
    if (mounted) setState(() => _adding = false);
  }

  @override
  Widget build(BuildContext context) {
    const dot = {'low': Color(0xFF9CA3AF), 'medium': Color(0xFFF59E0B), 'high': Color(0xFFEF4444)};
    return Scaffold(
      appBar: AppBar(title: Text('To-do list${_items.isEmpty ? '' : ' · ${_items.length}'}')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
          child: SegmentedButton<bool>(
            segments: const [ButtonSegment(value: false, label: Text('To do'), icon: Icon(Icons.radio_button_unchecked, size: 16)), ButtonSegment(value: true, label: Text('Done'), icon: Icon(Icons.check_circle_outline_rounded, size: 16))],
            selected: {_done},
            onSelectionChanged: (v) { setState(() { _done = v.first; _loading = true; }); _load(); },
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null && _items.isEmpty
                  ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text(_error!), TextButton(onPressed: _load, child: const Text('Retry'))]))
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: _items.isEmpty
                          ? ListView(children: [const SizedBox(height: 100), Icon(Icons.checklist_rounded, size: 56, color: context.mutedColor), const SizedBox(height: 12), Center(child: Text(_done ? 'Nothing finished yet.' : 'Nothing to do. Nice.', style: TextStyle(color: context.mutedColor)))])
                          : ListView.separated(
                              itemCount: _items.length,
                              separatorBuilder: (_, __) => const Divider(height: 1, indent: 56),
                              itemBuilder: (_, i) {
                                final t = _items[i];
                                final due = DateTime.tryParse('${t['due_at'] ?? ''}')?.toLocal();
                                final late = due != null && !_done && due.isBefore(DateTime.now());
                                return ListTile(
                                  enabled: _busy != (t['id'] as num?)?.toInt(),
                                  onTap: () => _toggle(t),
                                  leading: Icon(_done ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded, color: _done ? const Color(0xFF16A34A) : null),
                                  title: Text.rich(TextSpan(children: [TextSpan(text: '● ', style: TextStyle(color: dot['${t['priority']}'] ?? Colors.grey)), TextSpan(text: '${t['title']}')]), style: TextStyle(decoration: _done ? TextDecoration.lineThrough : null)),
                                  subtitle: due == null ? null : Text('Due ${DateFormat('d MMM, h:mm a').format(due)}', style: TextStyle(fontSize: 12, color: late ? const Color(0xFFB91C1C) : null)),
                                );
                              },
                            ),
                    ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(12, 6, 12, 8 + MediaQuery.of(context).viewInsets.bottom),
            child: Row(children: [
              Expanded(child: TextField(controller: _draft, maxLength: 200, textInputAction: TextInputAction.done, onSubmitted: (_) => _add(), decoration: const InputDecoration(hintText: 'Add a to-do…', counterText: '', isDense: true, border: OutlineInputBorder()))),
              const SizedBox(width: 8),
              IconButton.filled(onPressed: _adding ? null : _add, icon: _adding ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.add_rounded)),
            ]),
          ),
        ),
      ]),
    );
  }
}
