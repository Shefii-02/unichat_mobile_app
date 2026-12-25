import 'package:unichat_mobile_app/core/utils/dial.dart';
import 'package:unichat_mobile_app/core/widgets/brand_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unichat_mobile_app/features/workspace_home/sales_home_prefs.dart';
import 'package:unichat_mobile_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:unichat_mobile_app/features/chats/presentation/pages/wa_session_chat_room_page.dart';
import 'package:unichat_mobile_app/features/modules/wa_chat_api.dart';
import 'package:go_router/go_router.dart';
import 'package:unichat_mobile_app/core/theme/app_theme.dart';
import 'package:unichat_mobile_app/core/theme/mockup_palette.dart';
import 'package:unichat_mobile_app/features/modules/_shared.dart';
import 'package:unichat_mobile_app/features/wa_cloud/presentation/pages/wa_cloud_inbox_page.dart';
import 'package:unichat_mobile_app/features/workspace_home/ws_style.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unichat_mobile_app/core/api/sales_api.dart';
import 'package:unichat_mobile_app/core/api/contacts_api.dart';
import 'package:unichat_mobile_app/core/api/crm_api.dart';
import 'package:unichat_mobile_app/core/api/installments_api.dart';
import 'package:unichat_mobile_app/core/api/leads_api.dart';
import 'package:unichat_mobile_app/core/api/staff_api.dart';

/// The Sales dashboard's work lists as horizontal tabs — Hot leads, Today's tasks, Today's follow-ups, Today's installment follow-ups.
/// Each tab loads the latest 10 and a "Load more" button fetches the next 10 (GET /sales/me/{hot-leads|tasks|follow-ups|installments}). Every row has: call, WhatsApp (wa.me),
/// the WA Cloud inbox chat, and a "note / activity" sheet (tapping the row opens that sheet too).
class SalesFeed extends ConsumerStatefulWidget {
  const SalesFeed({super.key, this.onChanged}) : rowItem = null;

  /// A single lead card with the same swipe / tap / long-press behaviour as the Hot leads tab (used by the My Leads list). [rowItem] uses the
  /// feed's shape: id, lead_id, name, phone, subtitle, at, priority, source, origin, stage, email.
  const SalesFeed.row({super.key, required Map<String, dynamic> this.rowItem, this.onChanged});

  final Map<String, dynamic>? rowItem;

  /// Called after a note / activity was saved, so the dashboard's counters can refresh.
  final VoidCallback? onChanged;

  @override
  ConsumerState<SalesFeed> createState() => _SalesFeedState();
}

class _TabData {
  List<Map<String, dynamic>> items = [];
  bool loading = false, loaded = false, hasMore = false;
  String? error;
}

class _SalesFeedState extends ConsumerState<SalesFeed> {
  static const _pageSize = 10;
  static const _tabs = [
    ('new', 'New leads', 'No new leads right now.'),
    ('hot', 'Hot leads', 'New leads assigned to you will appear here.'),
    ('missed', 'Missed follow-ups', 'No missed follow-ups — nice.'),
    ('starred', 'Star leads', 'Leads you star will appear here.'),
    ('assigned_today', 'Assigned today', 'No leads were assigned to you today.'),
    ('todo', 'To-do list', ''),
    ('notes', 'Sticky notes', ''),
    ('tasks', "Today's tasks", 'No tasks due today — nice.'),
    ('followups', "Today's follow-ups", 'No follow-ups due today — nice.'),
    ('installments', 'Installment follow-ups', 'No installments to follow up today.'),
  ];

  final _data = {for (final t in _tabs) t.$1: _TabData()};
  String _tab = 'new';
  // Tasks tab: Overdue / Today / Completed today, with counts from the feed; an empty one is hidden
  String _scope = 'today';
  Map<String, int> _counts = const {};
  static const _scopes = [('overdue', 'Overdue'), ('today', 'Today'), ('done', 'Completed')];

  @override
  void initState() {
    super.initState();
    if (widget.rowItem != null) return;
    for (final k in ref.read(salesTabsProvider)) {
      _openTab(k, select: false);
    }
  }

  /// Lists that are rows of leads (opening one goes to the lead).
  static bool _isLead(String t) => const {'new', 'hot', 'missed', 'starred', 'assigned_today'}.contains(t);

  /// To-do and Sticky notes have no list here — they open their own page. Anything else is selected and loaded once.
  void _openTab(String k, {bool select = true}) {
    if (k == 'todo' || k == 'notes') {
      if (select) context.push(k == 'todo' ? '/todo' : '/sticky-notes');
      return;
    }
    if (select) setState(() => _tab = k);
    if (!_data[k]!.loaded) _load(k);
  }

  Future<void> _load(String tab, {bool more = false}) async {
    final d = _data[tab]!;
    if (d.loading) return;
    setState(() {
      d.loading = true;
      d.error = null;
    });
    try {
      final res = await SalesMeApi.forTab(tab, offset: more ? d.items.length : 0, limit: _pageSize, scope: tab == 'tasks' ? _scope : null);
      final rows = res.items;
      if (!mounted) return;
      String? switchTo;
      final c = res.counts;
      if (tab == 'tasks' && c != null) {
        _counts = c;
        // the open scope ran out (or was empty) — move to the first one that has something
        if ((c[_scope] ?? 0) == 0) {
          for (final sc in _scopes) {
            if ((c[sc.$1] ?? 0) > 0) {
              switchTo = sc.$1;
              break;
            }
          }
        }
      }
      setState(() {
        d.items = more ? [...d.items, ...rows] : rows;
        d.hasMore = res.hasMore;
        d.loaded = true;
      });
      if (switchTo != null) {
        _scope = switchTo;
        d.loading = false;
        return _load(tab);
      }
    } catch (e) {
      if (mounted) setState(() => d.error = apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => d.loading = false);
    }
  }

  Future<void> _launch(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null) await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  String _digits(Object? phone) => '${phone ?? ''}'.replaceAll(RegExp(r'[^0-9]'), '');

  void _toast(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  /// WhatsApp: a small sheet to pick where to chat — WA Chat (each connected session), WA Cloud (each connected number, its inbox thread with this
  /// contact) or your own WhatsApp on this phone (wa.me).
  Future<void> _whatsApp(Map<String, dynamic> it) async {
    final phone = _digits(it['phone']);
    if (phone.isEmpty) return _toast('No phone number on this one.');
    final name = '${it['name'] ?? phone}';
    Future<List<Map<String, dynamic>>> safe(Future<List<Map<String, dynamic>>> f) => f.catchError((_) => <Map<String, dynamic>>[]);
    final sessions = safe(WaChatApi.sessions());
    final numbers = safe(Api.list('/phone-numbers'));
    final convs = safe(ContactsApi.conversations(0, queryParameters: {'phone': phone}).then((r) => asRows((r.data as Map)['conversations'])));
    final loaded = Future.wait([sessions, numbers, convs]);
    if (!mounted) return;
    const connected = {'ready', 'connected', 'working', 'authenticated'};

    Widget header(String t) => Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 2), child: Text(t, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: .4, color: Color(0xFF5B5A6B))));
    Widget tile(IconData icon, Color color, String title, String sub, VoidCallback? onTap) => ListTile(
          dense: true,
          visualDensity: VisualDensity.compact,
          enabled: onTap != null,
          leading: CircleAvatar(radius: 16, backgroundColor: color.withValues(alpha: .12), child: Icon(icon, size: 17, color: color)),
          title: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          subtitle: Text(sub, style: const TextStyle(fontSize: 11.5)),
          trailing: onTap == null ? null : const Icon(Icons.chevron_right_rounded, size: 18),
          onTap: onTap,
        );

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * .6),
          child: FutureBuilder<List<List<Map<String, dynamic>>>>(
            future: loaded,
            builder: (c, snap) {
              final ready = snap.connectionState == ConnectionState.done && snap.hasData;
              final waChat = ready ? snap.data![0].where((x) => connected.contains('${x['status']}'.toLowerCase())).toList() : <Map<String, dynamic>>[];
              final cloud = ready ? snap.data![1].where((x) => x['is_active'] != false).toList() : <Map<String, dynamic>>[];
              final chats = ready ? snap.data![2] : <Map<String, dynamic>>[];
              return SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 4, 0),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('Open WhatsApp · $name', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                          Text('+$phone', style: TextStyle(fontSize: 12, color: Color(0xFF5B5A6B))),
                        ]),
                      ),
                      IconButton(tooltip: 'Close', icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(ctx)),
                    ]),
                  ),
                  if (!ready && snap.connectionState != ConnectionState.done)
                    const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator(strokeWidth: 2))),
                  if (ready) ...[
                    if (waChat.isNotEmpty) header('WA CHAT'),
                    for (final se in waChat)
                      tile(Icons.forum_rounded, const Color(0xFF1E8E4E), '${se['phone'] ?? se['session_name'] ?? 'Session'}', '${se['display_name'] ?? se['session_name'] ?? 'WA Chat session'}', () {
                        final key = ProviderScope.containerOf(context).read(authProvider).value?.waContactToken;
                        if (key == null) return _toast('WA Chat is not available for this account.');
                        Navigator.pop(ctx);
                        final sn = '${se['session_name'] ?? ''}';
                        Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => WaSessionChatRoomPage(
                            sessionName: sn,
                            sessionLabel: '${se['display_name'] ?? se['phone'] ?? sn}',
                            apiKey: key,
                            chatId: '$phone@c.us',
                            chatName: name,
                            isGroup: false,
                            allChats: const [],
                          ),
                        ));
                      }),
                    if (cloud.isNotEmpty) header('WA CLOUD'),
                    for (final nb in cloud)
                      () {
                        final cv = chats.where((x) => n(x['wa_phone_number_id'])?.toInt() == n(nb['id'])?.toInt()).toList();
                        return tile(
                          Icons.cloud_rounded,
                          const Color(0xFF2B5E9E),
                          '${nb['display_number'] ?? nb['phone_number_id'] ?? 'Number'}',
                          '${nb['label'] ?? 'WhatsApp Cloud'}${cv.isEmpty ? ' · no chat yet' : ''}',
                          cv.isEmpty
                              ? () => _toast('No chat with this contact on that number yet — start one from the WA Cloud inbox with a template.')
                              : () {
                                  Navigator.pop(ctx);
                                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => WaCloudThreadPage(conversation: {...cv.first, 'contact_name': it['name']})));
                                },
                        );
                      }(),
                  ],
                  header('OWN WHATSAPP'),
                  tile(Icons.phone_android_rounded, const Color(0xFF25A35A), '+$phone', 'WhatsApp on this phone', () {
                    Navigator.pop(ctx);
                    _launch('https://wa.me/$phone');
                  }),
                  const SizedBox(height: 8),
                ]),
              );
            },
          ),
        ),
      ),
    );
  }

  void _call(Map<String, dynamic> it) => _digits(it['phone']).isEmpty ? _toast('No phone number on this one.') : _launch(dialUrl(it['phone']));

  /// One sheet for both: a plain note, or a logged call / message / meeting with its outcome and next follow-up.
  Future<void> _addActivity(Map<String, dynamic> it, {String kind = 'note'}) async {
    final leadId = n(it['lead_id'])?.toInt();
    if (leadId == null) return _toast('This item is not linked to a lead.');
    final data = <String, dynamic>{};
    DateTime? next;
    final ok = await showFormSheet(
      context,
      title: 'Note · ${it['name'] ?? 'Lead'}',
      submitLabel: 'Save',
      fields: (ctx) => [
        FSelect<String>(
          label: 'Type',
          options: const ['note', 'call', 'message', 'meeting', 'visit', 'other'],
          initial: kind,
          labelOf: (v) => v[0].toUpperCase() + v.substring(1),
          onSaved: (v) => data['kind'] = v ?? 'note',
        ),
        FSelect<String>(label: 'Outcome (for calls / messages)', options: const ['connected', 'not_reachable', 'callback', 'interested', 'not_interested', 'wrong_number'], labelOf: (v) => v.replaceAll('_', ' '), onSaved: (v) { if (v != null) data['outcome'] = v; }),
        FText(label: 'Notes', required: true, maxLines: 4, onSaved: (v) => data['notes'] = v),
        StatefulBuilder(
          builder: (c, set) => OutlinedButton.icon(
            icon: const Icon(Icons.event_rounded),
            label: Text(next == null ? 'Next follow-up (optional)' : 'Follow up ${next.toString().substring(0, 16)}'),
            onPressed: () async {
              final d = await showDatePicker(context: c, initialDate: DateTime.now().add(const Duration(days: 1)), firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 730)));
              if (d == null || !c.mounted) return;
              final t = await showTimePicker(context: c, initialTime: const TimeOfDay(hour: 10, minute: 0));
              if (t == null) return;
              set(() => next = DateTime(d.year, d.month, d.day, t.hour, t.minute));
            },
          ),
        ),
      ],
      onSubmit: () async {
        final notes = '${data['notes']}';
        if (data['kind'] == 'note') {
          await LeadsApi.addNote(leadId, data: {'content': notes});
          // a note can still carry the next follow-up date
          if (next != null) await LeadsApi.addActivity(leadId, data: {'kind': 'other', 'notes': notes, 'next_follow_up_at': next!.toIso8601String()});
        } else {
          await LeadsApi.addActivity(leadId, data: {...data, if (next != null) 'next_follow_up_at': next!.toIso8601String()});
        }
      },
    );
    if (ok) {
      _toast('Saved.');
      widget.onChanged?.call();
    }
  }

  String _count(String key) {
    final d = _data[key]!;
    if (!d.loaded) return '';
    if (key == 'tasks' && _counts.isNotEmpty) return ' ${(_counts['overdue'] ?? 0) + (_counts['today'] ?? 0)}';
    return ' ${d.items.length}${d.hasMore ? '+' : ''}';
  }

  @override
  Widget build(BuildContext context) {
    if (widget.rowItem != null) return Padding(padding: const EdgeInsets.only(bottom: 8), child: _row(widget.rowItem!));
    final tabs = ref.watch(salesTabsProvider);
    if (!tabs.contains(_tab)) {
      _tab = tabs.firstWhere((k) => k != 'todo' && k != 'notes', orElse: () => 'new');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_data[_tab]!.loaded) _load(_tab);
      });
    }
    final d = _data[_tab]!;
    final empty = _tabs.firstWhere((t) => t.$1 == _tab).$3;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // segmented control: the selected tab is a white pill, the label carries the count
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(color: const Color(0xFFE9EAF0), borderRadius: BorderRadius.circular(10)),
          child: SingleChildScrollView(
           scrollDirection: Axis.horizontal,
           child: Row(children: [
            for (final t in tabs.map((k) => _tabs.firstWhere((e) => e.$1 == k)))
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1),
                child: Semantics(
                  button: true,
                  selected: t.$1 == _tab,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _openTab(t.$1),
                    child: Container(
                      height: 34,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: t.$1 == _tab ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(8)),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('${_short[t.$1]}${_count(t.$1)}', maxLines: 1, style: TextStyle(fontSize: 12, fontWeight: t.$1 == _tab ? FontWeight.w600 : FontWeight.w400, color: t.$1 == _tab ? const Color(0xFF16151F) : const Color(0xFF5B5A6B))),
                      ),
                    ),
                  ),
                ),
              ),
          ]),
          ),
        ),
        const SizedBox(height: 10),
        if (_tab == 'tasks' && _scopes.where((sc) => (_counts[sc.$1] ?? 0) > 0).isNotEmpty) ...[
          Row(children: [
            for (final sc in _scopes)
              if ((_counts[sc.$1] ?? 0) > 0)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text('${sc.$2} ${_counts[sc.$1]}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: sc.$1 == _scope ? Colors.white : (sc.$1 == 'overdue' ? const Color(0xFFB42318) : const Color(0xFF3D3C4D)))),
                    selected: sc.$1 == _scope,
                    showCheckmark: false,
                    selectedColor: sc.$1 == 'overdue' ? const Color(0xFFB42318) : sc.$1 == 'done' ? const Color(0xFF1E8E4E) : const Color(0xFF4F46E5),
                    backgroundColor: Colors.white,
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) {
                      setState(() => _scope = sc.$1);
                      _load('tasks');
                    },
                  ),
                ),
          ]),
          const SizedBox(height: 8),
        ],
        if (d.error != null && d.items.isEmpty)
          WsLoadError(d.error, () => _load(_tab))
        else if (!d.loaded)
          const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator(strokeWidth: 2)))
        else if (d.items.isEmpty)
          Padding(padding: const EdgeInsets.symmetric(vertical: 20), child: Center(child: Text(empty, style: TextStyle(fontSize: 12, color: Color(0xFF5B5A6B)))))
        else
          Column(children: [for (final it in d.items) Padding(padding: const EdgeInsets.only(bottom: 8), child: _row(it))]),
        if (d.loaded && d.hasMore)
          Align(
            alignment: Alignment.center,
            child: TextButton(
              onPressed: d.loading ? null : () => _load(_tab, more: true),
              child: d.loading ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Load more'),
            ),
          ),
      ]),
    );
  }

  static const _short = {'new': 'New leads', 'hot': 'Hot leads', 'tasks': 'Tasks', 'followups': 'Follow-ups', 'missed': 'Missed', 'installments': 'Installments', 'starred': 'Starred', 'assigned_today': 'Assigned today', 'todo': 'To-do', 'notes': 'Notes'};

  Widget _circle(IconData icon, String label, Color bg, Color fg, VoidCallback onTap, {Widget? image}) => Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Container(width: 44, height: 44, alignment: Alignment.center, child: image != null ? SizedBox(width: 40, height: 40, child: image) : Container(width: 44, height: 44, decoration: BoxDecoration(color: bg, shape: BoxShape.circle), child: Icon(icon, size: 18, color: fg))),
        ),
      );

  /// Small tinted action button shown inside a task row.
  Widget _rowBtn(IconData icon, String label, Color color, VoidCallback onTap) => InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(border: Border.all(color: color.withValues(alpha: .45)), borderRadius: BorderRadius.circular(8)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF3D3C4D))),
          ]),
        ),
      );

  String _dmy(String ymd) {
    final d = DateTime.tryParse(ymd);
    return d == null ? ymd : '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  static String _pretty(Object? v) {
    final t = '${v ?? ''}'.replaceAll('_', ' ').trim();
    return t.isEmpty ? '' : t[0].toUpperCase() + t.substring(1);
  }

  static (Color, Color) _prioColors(String p) => switch (p) {
        'urgent' || 'high' => (const Color(0xFFFDECEA), const Color(0xFFB42318)),
        'medium' => (const Color(0xFFFEF3E2), const Color(0xFFB54708)),
        'low' => (const Color(0xFFEAF2FB), const Color(0xFF2B5E9E)),
        _ => (const Color(0xFFEEEEF3), const Color(0xFF5B5A6B)),
      };

  Widget _chip(String text, Color bg, Color fg, {IconData? icon}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 11, color: fg), const SizedBox(width: 3)],
          Text(text, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: fg)),
        ]),
      );

  /// What a task is really about, from its type and wording (types are todo / call / whatsapp / email / meeting / followup; visits, appointments,
  /// demos and R&D are scheduled under meeting / todo with that in the title).
  (String label, IconData icon, String activity) _taskKind(Map<String, dynamic> it) {
    final text = '${it['title'] ?? ''} ${it['description'] ?? ''}'.toLowerCase();
    final type = '${it['type'] ?? ''}';
    if (RegExp(r'site\s*visit|\bvisit\b').hasMatch(text)) return ('Site visit', Icons.location_on_rounded, 'visit');
    if (text.contains('appointment')) return ('Appointment', Icons.event_available_rounded, 'meeting');
    if (text.contains('demo')) return ('Demo', Icons.slideshow_rounded, 'meeting');
    if (RegExp(r'r\s*&\s*d|\brnd\b|research').hasMatch(text)) return ('R&D', Icons.science_rounded, 'note');
    return switch (type) {
      'call' => ('Call', Icons.phone_rounded, 'call'),
      'whatsapp' => ('WhatsApp', Icons.chat_rounded, 'message'),
      'email' => ('Email', Icons.email_rounded, 'message'),
      'meeting' => ('Meeting', Icons.groups_rounded, 'meeting'),
      'followup' => ('Follow-up', Icons.event_repeat_rounded, 'call'),
      _ => ('To-do', Icons.checklist_rounded, 'note'),
    };
  }

  Widget _sheetAction(IconData icon, String label, VoidCallback onTap, {bool primary = false}) {
    // tasks: the same plain icon + label style as the row buttons, icon coloured by what it does
    if (_tab == 'tasks') {
      final color = switch (label) {
        'Complete' || 'Call now' || 'Call' || 'WhatsApp chat' || 'WhatsApp' => const Color(0xFF1E8E4E),
        'Reject' => const Color(0xFFB42318),
        'Reopen task' => const Color(0xFF5B5A6B),
        _ => const Color(0xFF2563EB),
      };
      return Padding(padding: const EdgeInsets.only(right: 10, bottom: 8), child: _rowBtn(icon, label, color, onTap));
    }
    // lead sheets: equal-width tinted buttons, two per row, the tint taken from the icon colour
    final color = switch (label) {
      'Call' || 'Call now' => const Color(0xFF2F7D73),
      'WhatsApp' || 'WhatsApp chat' => const Color(0xFF25A35A),
      'Open lead' || 'Edit' => const Color(0xFF2563EB),
      'Record payment' => const Color(0xFF1E8E4E),
      'Waive' => const Color(0xFFB42318),
      _ => const Color(0xFF4F46E5),
    };
    final w = (MediaQuery.of(context).size.width - 40 - 8) / 2;
    return SizedBox(
      width: w,
      child: Material(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 6),
              Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color))),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _kv(String k, String v) => v.isEmpty
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 92, child: Text(k, style: TextStyle(fontSize: 12, color: Color(0xFF5B5A6B)))),
            Expanded(child: Text(v, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500))),
          ]),
        );

  /// One small sheet per action on a task — mode `edit` (title, description, priority, due date), `complete` (completion note) or `reject` (reason).
  Future<void> _taskSheet(Map<String, dynamic> it, String mode) async {
    final res = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _TaskActionSheet(task: it, mode: mode),
    );
    if (res == null || !mounted) return;
    final reject = res['action'] == 'rejected';
    final edit = res['action'] == 'edit';
    final msg = ScaffoldMessenger.of(context);
    try {
      await CrmApi.updateTask(it['id'], data: res['patch']);
      final note = '${res['note'] ?? ''}';
      final leadId = n(it['lead_id'])?.toInt();
      if (!reject && note.isNotEmpty && leadId != null) {
        await LeadsApi.addNote(leadId, data: {'content': 'Task "${res['patch']['title'] ?? it['title']}" completed — $note'});
      }
      widget.onChanged?.call();
      _load(_tab);
      if (edit) {
        msg.showSnackBar(const SnackBar(content: Text('Task updated.')));
        return;
      }
      msg
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(reject ? 'Task rejected.' : 'Task completed.'),
          duration: const Duration(seconds: 6),
          action: SnackBarAction(
            label: 'UNDO',
            onPressed: () async {
              try {
                await CrmApi.updateTask(it['id'], data: {'status': 'open'});
                widget.onChanged?.call();
                if (mounted) _load(_tab);
              } catch (e) {
                msg.showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
              }
            },
          ),
        ));
    } catch (e) {
      msg.showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
    }
  }

  // ── Installment actions — the same four forms and endpoints as the website's installments page ──
  Map<String, dynamic> _inst(Map<String, dynamic> it) => (it['inst'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};

  String _ymd(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Widget _dateField(String label, DateTime? Function() get, void Function(DateTime?) set, {DateTime? first, DateTime? last, bool clearable = false}) => StatefulBuilder(
        builder: (c, setState) => Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.event_rounded, size: 18),
              label: Align(alignment: Alignment.centerLeft, child: Text(get() == null ? label : '$label: ${_ymd(get()!)}')),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: () async {
                final base = get() ?? DateTime.now();
                final d = await showDatePicker(
                  context: c,
                  initialDate: first != null && base.isBefore(first) ? first : (last != null && base.isAfter(last) ? last : base),
                  firstDate: first ?? DateTime.now().subtract(const Duration(days: 730)),
                  lastDate: last ?? DateTime.now().add(const Duration(days: 1095)),
                );
                if (d != null) setState(() => set(d));
              },
            ),
          ),
          if (clearable && get() != null) IconButton(tooltip: 'Clear', icon: const Icon(Icons.close_rounded), onPressed: () => setState(() => set(null))),
        ]),
      );

  Future<void> _afterInstAction(bool ok, String msg) async {
    if (!ok || !mounted) return;
    _toast(msg);
    widget.onChanged?.call();
    _load(_tab);
  }

  Future<void> _recordPayment(Map<String, dynamic> it) async {
    final i = _inst(it);
    final data = <String, dynamic>{};
    DateTime? paidOn = DateTime.now();
    final feeDue = n(i['fee_due']) ?? 0;
    final ok = await showFormSheet(
      context,
      title: 'Record payment — installment ${i['seq'] ?? it['seq'] ?? ''}',
      submitLabel: 'Save',
      fields: (ctx) => [
        FNumber(label: 'Amount received (balance ₹${n(i['balance'])?.toStringAsFixed(0) ?? ''})', required: true, initial: n(i['balance']), onSaved: (v) => data['amount'] = v ?? 0),
        if (feeDue > 0) FNumber(label: 'Late fee collected (due ₹${feeDue.toStringAsFixed(0)})', initial: feeDue, onSaved: (v) => data['late_fee_amount'] = v ?? 0),
        _dateField('Paid on', () => paidOn, (d) => paidOn = d, last: DateTime.now()),
        FText(label: 'Method', hint: 'UPI, cash, card…', onSaved: (v) { if (v.isNotEmpty) data['method'] = v; }),
        FText(label: 'Reference', hint: 'Transaction id / receipt no.', onSaved: (v) { if (v.isNotEmpty) data['reference'] = v; }),
      ],
      onSubmit: () async {
        await InstallmentsApi.pay(it['id'], data: {...data, 'paid_on': _ymd(paidOn ?? DateTime.now())});
      },
    );
    await _afterInstAction(ok, 'Payment recorded.');
  }

  Future<void> _installmentFollowUp(Map<String, dynamic> it) async {
    final i = _inst(it);
    final data = <String, dynamic>{};
    DateTime? promised = DateTime.tryParse('${i['promised_on'] ?? ''}');
    final ok = await showFormSheet(
      context,
      title: 'Follow-up — installment ${i['seq'] ?? it['seq'] ?? ''}',
      fields: (ctx) => [
        FText(label: 'What happened?', hint: 'Called, will pay on Friday…', maxLines: 3, onSaved: (v) { if (v.isNotEmpty) data['note'] = v; }),
        _dateField('Promised to pay on', () => promised, (d) => promised = d, first: DateTime.now().subtract(const Duration(days: 30)), clearable: true),
      ],
      onSubmit: () async {
        await InstallmentsApi.followUp(it['id'], data: {...data, if (promised != null) 'promised_on': _ymd(promised!)});
      },
    );
    await _afterInstAction(ok, 'Follow-up saved.');
  }

  /// HR only: due date, amount and who follows it up.
  Future<void> _editInstallment(Map<String, dynamic> it) async {
    final i = _inst(it);
    final staff = await StaffApi.list().catchError((_) => <Map<String, dynamic>>[]);
    if (!mounted) return;
    const dflt = 'Lead owner / default', nobody = 'No one — only HR can act on it';
    final byName = {for (final st in staff) '${st['name']}': st['id']};
    final cur = i['no_followup'] == true || i['no_followup'] == 1
        ? nobody
        : staff.where((st) => '${st['id']}' == '${i['assigned_to']}').map((st) => '${st['name']}').firstOrNull ?? dflt;
    DateTime? due = DateTime.tryParse('${i['due_date'] ?? ''}');
    num? amount;
    String who = cur;
    final ok = await showFormSheet(
      context,
      title: 'Edit installment ${i['seq'] ?? it['seq'] ?? ''}',
      fields: (ctx) => [
        _dateField('Due date', () => due, (d) => due = d),
        FNumber(label: 'Amount (₹)', required: true, initial: n(i['amount']), onSaved: (v) => amount = v),
        FSelect<String>(label: 'Follow-up by', options: [dflt, nobody, ...byName.keys], initial: cur, onSaved: (v) => who = v ?? dflt),
        const Padding(padding: EdgeInsets.only(top: 4), child: Text('If you change an amount, make sure the installments still add up to the plan total.', style: TextStyle(fontSize: 11, color: Color(0xFF8A8A99)))),
      ],
      onSubmit: () async {
        await InstallmentsApi.update(it['id'], data: {
          if (due != null) 'due_date': _ymd(due!),
          if (amount != null) 'amount': amount,
          'assigned_to': who == dflt || who == nobody ? null : byName[who],
          'no_followup': who == nobody,
        });
      },
    );
    await _afterInstAction(ok, 'Saved.');
  }

  /// HR only: write the installment off, with a reason.
  Future<void> _waiveInstallment(Map<String, dynamic> it) async {
    final data = <String, dynamic>{};
    final ok = await showFormSheet(
      context,
      title: 'Waive installment ${_inst(it)['seq'] ?? it['seq'] ?? ''}',
      submitLabel: 'Waive',
      fields: (ctx) => [FText(label: 'Reason for waiving this installment', required: true, maxLines: 3, onSaved: (v) => data['reason'] = v)],
      onSubmit: () async {
        await InstallmentsApi.waive(it['id'], data: data);
      },
    );
    await _afterInstAction(ok, 'Waived.');
  }

  Future<void> _reopen(Map<String, dynamic> it) async {
    try {
      await CrmApi.toggleTask(it['id']);
      _toast('Task reopened.');
      widget.onChanged?.call();
      _load(_tab);
    } catch (e) {
      _toast(apiErrorMessage(e));
    }
  }

  String _when(Object? v) {
    final t = '${v ?? ''}';
    final d = DateTime.tryParse(t)?.toLocal();
    return d == null ? t : '${d.day}/${d.month}/${d.year} ${time12(t)}';
  }

  /// Lead overview + the latest logged activities (loaded when the details sheet opens).
  Widget _leadInsight(int leadId) => FutureBuilder<List<Object>>(
        future: Future.wait<Object>([
          LeadsApi.get(leadId).catchError((_) => <String, dynamic>{}),
          LeadsApi.activities(leadId).catchError((_) => <Map<String, dynamic>>[]),
        ]),
        builder: (c, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))));
          }
          final lead = (snap.data?[0] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
          final acts = ((snap.data?[1] as List?) ?? const []).whereType<Map>().map((e) => e.cast<String, dynamic>()).take(5).toList();
          final assigned = lead['assigned_to'] is Map ? '${(lead['assigned_to'] as Map)['name'] ?? ''}' : '${lead['assigned_name'] ?? lead['assignee'] ?? ''}';
          final cats = lead['categories'] is List ? (lead['categories'] as List).join(', ') : '${lead['category'] ?? ''}';
          Widget title(String t) => Padding(padding: const EdgeInsets.only(top: 12, bottom: 4), child: Text(t, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)));
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            title('Lead overview'),
            _kv('Created', lead['created_at'] == null ? '' : _when(lead['created_at'])),
            _kv('Assigned to', assigned),
            _kv('Category', cats),
            _kv('Next follow-up', lead['next_follow_up_at'] == null ? '' : _when(lead['next_follow_up_at'])),
            _kv('Last contact', lead['last_contacted_at'] == null ? '' : _when(lead['last_contacted_at'])),
            _kv('Notes', '${lead['notes'] ?? ''}'),
            title('Recent activity'),
            if (acts.isEmpty)
              const Text('No activity logged yet.', style: TextStyle(fontSize: 12, color: Color(0xFF5B5A6B)))
            else
              for (final a in acts)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(switch ('${a['kind']}') { 'call' => Icons.call_rounded, 'message' => Icons.chat_rounded, 'meeting' => Icons.groups_rounded, 'visit' => Icons.location_on_rounded, _ => Icons.notes_rounded }, size: 16, color: const Color(0xFF5B5A6B)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text([_pretty(a['kind']), if ('${a['outcome'] ?? ''}'.isNotEmpty) _pretty(a['outcome'])].join(' · '), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                        Text('${_when(a['happened_at'] ?? a['created_at'])}${'${a['by'] ?? ''}'.isEmpty ? '' : ' · ${a['by']}'}', style: TextStyle(fontSize: 11, color: Color(0xFF5B5A6B))),
                        if ('${a['notes'] ?? ''}'.isNotEmpty) Text('${a['notes']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                      ]),
                    ),
                  ]),
                ),
          ]);
        },
      );

  /// Long-press: the lead's details and, for tasks, the actions that fit that kind of task.
  void _details(Map<String, dynamic> it) {
    final tab = _tab;
    final isTask = tab == 'tasks' || tab == 'followups';
    final kind = isTask ? _taskKind(it) : null;
    final at = '${it['at'] ?? ''}';
    final src = _pretty(it['origin']).isNotEmpty ? _pretty(it['origin']) : _pretty(it['source']);
    final leadId = n(it['lead_id'])?.toInt();
    final email = '${it['email'] ?? ''}';
    final hasPhone = _digits(it['phone']).isNotEmpty;
    void close(BuildContext c, VoidCallback f) {
      Navigator.pop(c);
      f();
    }

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              if (kind != null) ...[Icon(kind.$2, size: 22, color: const Color(0xFF4F46E5)), const SizedBox(width: 8)],
              Expanded(child: Text('${isTask ? it['title'] ?? '' : it['name'] ?? ''}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
              IconButton(tooltip: 'Close', visualDensity: VisualDensity.compact, icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(ctx)),
            ]),
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 4, children: [
              if (kind != null) _chip(kind.$1, const Color(0xFFEEEBFE), const Color(0xFF4F46E5)),
              if ('${it['priority'] ?? ''}'.isNotEmpty) _chip('${_pretty(it['priority'])} priority', _prioColors('${it['priority']}').$1, _prioColors('${it['priority']}').$2),
              if (src.isNotEmpty) _chip(src, const Color(0xFFEEEEF3), const Color(0xFF3D3C4D), icon: Icons.input_rounded),
              if (it['overdue'] == true) _chip('Overdue', const Color(0xFFFDECEA), const Color(0xFFB42318)),
            ]),
            const SizedBox(height: 10),
            if (isTask) _kv('Lead', '${it['name'] ?? ''}'),
            _kv('Phone', '${it['phone'] ?? ''}'),
            _kv('Email', email),
            _kv('Stage', _pretty(it['stage'])),
            _kv('Source', src),
            if (tab == 'installments') ...[
              _kv('Installment', '#${it['seq'] ?? ''}'),
              _kv('Amount', '₹${n(it['amount'])?.toStringAsFixed(0) ?? ''}'),
              _kv('Paid', (n(_inst(it)['paid']) ?? 0) > 0 ? '₹${n(_inst(it)['paid'])!.toStringAsFixed(0)}' : ''),
              _kv('Balance', '₹${n(_inst(it)['balance'])?.toStringAsFixed(0) ?? ''}'),
              _kv('Late fee due', (n(_inst(it)['fee_due']) ?? 0) > 0 ? '₹${n(_inst(it)['fee_due'])!.toStringAsFixed(0)}' : ''),
              _kv('Promised on', '${_inst(it)['promised_on'] ?? ''}'),
            ],
            if (isTask) _kv('Notes', '${it['description'] ?? ''}'),
            if (at.isNotEmpty) _kv(_isLead(tab) ? 'Last update' : 'Due', _isLead(tab) ? '${wsAgo(at)} ago' : (at.contains(':') && at.length > 10 ? '${at.substring(0, 10)} ${wsClock(at)}' : at)),
            if (leadId != null && tab != 'tasks') _leadInsight(leadId),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              // the action that matches the task comes first
              if (isTask && kind!.$3 == 'call' && hasPhone) _sheetAction(Icons.phone_rounded, 'Call now', () => close(ctx, () => _call(it)), primary: true),
              if (isTask && kind!.$3 == 'message' && hasPhone && '${it['type']}' == 'whatsapp') _sheetAction(Icons.chat_rounded, 'WhatsApp chat', () => close(ctx, () => _whatsApp(it)), primary: true),
              if (isTask && '${it['type']}' == 'email' && email.isNotEmpty) _sheetAction(Icons.email_rounded, 'Send email', () => close(ctx, () => _launch('mailto:$email')), primary: true),
              if (isTask && (kind!.$3 == 'meeting' || kind.$3 == 'visit') && leadId != null) _sheetAction(kind.$3 == 'visit' ? Icons.location_on_rounded : Icons.event_available_rounded, 'Log ${kind.$1.toLowerCase()}', () => close(ctx, () => _addActivity(it, kind: kind.$3)), primary: true),
              if (isTask && kind!.$3 == 'note' && leadId != null) _sheetAction(Icons.edit_note_rounded, 'Add note', () => close(ctx, () => _addActivity(it)), primary: true),
              if (isTask && it['done'] == true) _sheetAction(Icons.undo_rounded, 'Reopen task', () => close(ctx, () => _reopen(it)), primary: true) else if (isTask) ...[
                _sheetAction(Icons.check_circle_rounded, 'Complete', () => close(ctx, () => _taskSheet(it, 'complete')), primary: true),
                _sheetAction(Icons.edit_rounded, 'Edit', () => close(ctx, () => _taskSheet(it, 'edit'))),
                _sheetAction(Icons.cancel_outlined, 'Reject', () => close(ctx, () => _taskSheet(it, 'reject'))),
              ],
              if (hasPhone && tab != 'tasks' && !(isTask && kind!.$3 == 'call')) _sheetAction(Icons.phone_outlined, 'Call', () => close(ctx, () => _call(it))),
              if (hasPhone && tab != 'tasks' && !(isTask && '${it['type']}' == 'whatsapp')) _sheetAction(Icons.chat_outlined, 'WhatsApp', () => close(ctx, () => _whatsApp(it))),
              if (tab == 'installments') ...[
                _sheetAction(Icons.payments_rounded, 'Record payment', () => close(ctx, () => _recordPayment(it))),
                _sheetAction(Icons.event_repeat_rounded, 'Follow-up', () => close(ctx, () => _installmentFollowUp(it))),
                if (it['is_hr'] == true) _sheetAction(Icons.edit_rounded, 'Edit', () => close(ctx, () => _editInstallment(it))),
                if (it['is_hr'] == true) _sheetAction(Icons.block_rounded, 'Waive', () => close(ctx, () => _waiveInstallment(it))),
              ],
              if (!isTask && tab != 'installments' && leadId != null) _sheetAction(Icons.edit_note_rounded, 'Mark activity', () => close(ctx, () => _addActivity(it))),
              if (isTask && leadId != null && kind!.$3 != 'call' && kind.$3 != 'note') _sheetAction(Icons.edit_note_rounded, 'Mark activity', () => close(ctx, () => _addActivity(it)))
              else if (isTask && leadId != null && kind!.$3 == 'call') _sheetAction(Icons.edit_note_rounded, 'Log call', () => close(ctx, () => _addActivity(it, kind: 'call'))),
              if (leadId != null) _sheetAction(Icons.open_in_new_rounded, 'Open lead', () => close(ctx, () => context.push('/lead-detail/$leadId'))),
            ]),
          ]),
        ),
      ),
    );
  }

  /// One lead card: name, priority + lead-source chips, "stage · last touch", a coloured due line, and round Call / WhatsApp buttons.
  /// Swipe right = call, swipe left = WhatsApp, tap = note / activity sheet, long-press = details (with task actions).
  Widget _row(Map<String, dynamic> it) {
    final overdue = it['overdue'] == true;
    final at = '${it['at'] ?? ''}';
    final isTask = _tab == 'tasks' || _tab == 'followups';
    final name = '${_isLead(_tab) || _tab == 'installments' ? it['name'] ?? '' : it['title'] ?? ''}';
    final sub = [
      '${it['subtitle'] ?? ''}',
      if (_isLead(_tab) && at.isNotEmpty) '${wsAgo(at)} ago',
    ].where((x) => x.isNotEmpty).join(' · ');
    final String? due = it['done'] == true
        ? 'Completed${at.contains(':') && at.length > 10 ? ' · due ${wsClock(at)}' : ''}'
        : overdue
        ? 'Overdue${at.length >= 10 ? ' · ${wsAgo(at)}' : ''}'
        : (isTask || _tab == 'installments') && at.isNotEmpty
            ? 'Due today${at.contains(':') && at.length > 10 ? ' · ${wsClock(at)}' : ''}'
            : null;
    final isInst = _tab == 'installments';
    final inst = isInst ? _inst(it) : const <String, dynamic>{};
    String rs(Object? v) => '₹${n(v)?.toStringAsFixed(0) ?? '0'}';
    final money = isInst ? 'Paid ${rs(inst['paid'])} · Balance ${rs(inst['balance'])}' : null;
    final days = (n(inst['days_overdue']) ?? 0).toInt();
    final instInfo = <String>[
      if (isInst && '${inst['due_date'] ?? at}'.length >= 10) 'Due ${_dmy('${inst['due_date'] ?? at}')}${days > 0 ? ' · $days d late' : ''}',
      if (isInst && '${inst['assigned_name'] ?? ''}'.isNotEmpty) 'By ${inst['assigned_name']}',
      if (isInst && '${inst['last_followup_at'] ?? ''}'.isNotEmpty) 'Last follow-up ${wsAgo('${inst['last_followup_at']}')} ago',
    ];
    final prio = '${it['priority'] ?? ''}';
    final src = _pretty(it['origin']).isNotEmpty ? _pretty(it['origin']) : _pretty(it['source']);
    final kind = _tab == 'tasks' ? _taskKind(it) : null;
    final isTasksTab = _tab == 'tasks';
    final isDone = isTasksTab && it['done'] == true;
    final card = Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          if (isTasksTab || _tab == 'installments') return _details(it);
          final id = n(it['lead_id'])?.toInt();
          if ((_isLead(_tab) || _tab == 'followups') && id != null) {
            context.push('/lead-detail/$id');
            return;
          }
          _addActivity(it);
        },
        onLongPress: () => _details(it),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF16151F))),
                if ('${it['phone'] ?? ''}'.isNotEmpty && '${it['phone']}' != name) ...[
                  const SizedBox(height: 3),
                  Text('${it['phone']}', maxLines: 1, softWrap: false, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: Color(0xFF16151F))),
                ],
                const SizedBox(height: 3),
                Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Color(0xFF5B5A6B))),
                if (money != null) ...[
                  const SizedBox(height: 2),
                  Text(money, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF16151F))),
                ],
                if (instInfo.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(instInfo.join(' · '), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Color(0xFF5B5A6B))),
                ],
                if (isInst && (inst['status'] == 'partial' || '${inst['promised_on'] ?? ''}'.isNotEmpty || (n(inst['fee_due']) ?? 0) > 0)) ...[
                  const SizedBox(height: 5),
                  Wrap(spacing: 5, runSpacing: 4, children: [
                    if (inst['status'] == 'partial') _chip('Partial', const Color(0xFFFEF3E2), const Color(0xFFB54708)),
                    if ('${inst['promised_on'] ?? ''}'.isNotEmpty) _chip('Promised ${_dmy('${inst['promised_on']}')}', const Color(0xFFE6F6EC), const Color(0xFF1E8E4E), icon: Icons.handshake_rounded),
                    if ((n(inst['fee_due']) ?? 0) > 0) _chip('Late fee ${rs(inst['fee_due'])}', const Color(0xFFFDECEA), const Color(0xFFB42318)),
                  ]),
                ],
                if (prio.isNotEmpty || src.isNotEmpty || kind != null) ...[
                  const SizedBox(height: 5),
                  Wrap(spacing: 5, runSpacing: 4, children: [
                    if (kind != null) _chip(kind.$1, const Color(0xFFEEEBFE), const Color(0xFF4F46E5), icon: kind.$2),
                    if (it['done_today'] == true) _chip('Done today', const Color(0xFFE6F6EC), const Color(0xFF1E8E4E), icon: Icons.check_circle_rounded),   // already called / messaged today — sorted to the bottom of Hot leads
                    if (prio.isNotEmpty) _chip(_pretty(prio), _prioColors(prio).$1, _prioColors(prio).$2, icon: Icons.flag_rounded),
                    if (src.isNotEmpty) _chip(src, const Color(0xFFEEEEF3), const Color(0xFF3D3C4D), icon: Icons.input_rounded),
                  ]),
                ],
                if (due != null) ...[
                  const SizedBox(height: 4),
                  Text(due, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: it['done'] == true ? const Color(0xFF1E8E4E) : overdue ? const Color(0xFFB42318) : const Color(0xFFB54708))),
                ],
              ]),
            ),
            const SizedBox(width: 10),
            if (isDone)
              _circle(Icons.undo_rounded, 'Reopen task', const Color(0xFFEEEEF3), const Color(0xFF3D3C4D), () => _reopen(it))
            else if (isTasksTab)
              const SizedBox.shrink()
            else ...[
              _circle(Icons.phone_outlined, 'Call', const Color(0xFFE8F3F1), const Color(0xFF2F7D73), () => _call(it), image: const CallBrandIcon()),
              const SizedBox(width: 8),
              _circle(Icons.chat_rounded, 'WhatsApp', const Color(0xFF25A35A), Colors.white, () => _whatsApp(it), image: const WhatsAppBrandIcon()),
            ],
          ]),
        ),
      ),
    );
    Widget swipe(IconData icon, String label, Color bg, Alignment al) => Container(
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
          alignment: al,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, color: Colors.white),
            const SizedBox(width: 6),
            Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          ]),
        );
    return Dismissible(
      key: ValueKey('$_tab-${it['id']}'),
      direction: isDone ? DismissDirection.none : DismissDirection.horizontal,
      background: isTasksTab ? swipe(Icons.check_rounded, 'Complete', const Color(0xFF25A35A), Alignment.centerLeft) : isInst ? swipe(Icons.payments_rounded, 'Record payment', const Color(0xFF1E8E4E), Alignment.centerLeft) : swipe(Icons.phone_rounded, 'Call', const Color(0xFF2F7D73), Alignment.centerLeft),
      secondaryBackground: isTasksTab ? swipe(Icons.edit_rounded, 'Edit', const Color(0xFF4F46E5), Alignment.centerRight) : isInst ? swipe(Icons.event_repeat_rounded, 'Follow-up', const Color(0xFF4F46E5), Alignment.centerRight) : swipe(Icons.chat_rounded, 'WhatsApp', const Color(0xFF25A35A), Alignment.centerRight),
      // never really dismisses — the swipe only triggers the action and the card snaps back
      confirmDismiss: (dir) async {
        if (isTasksTab) {
          dir == DismissDirection.startToEnd ? _taskSheet(it, 'complete') : _taskSheet(it, 'edit');
        } else if (isInst) {
          dir == DismissDirection.startToEnd ? _recordPayment(it) : _installmentFollowUp(it);
        } else if (dir == DismissDirection.startToEnd) {
          _call(it);
        } else {
          _whatsApp(it);
        }
        return false;
      },
      child: card,
    );
  }
}

/// Bottom sheet for finishing a task: edit it, add a note, then submit as Completed or Rejected. Pops `{action, patch, note}`.
class _TaskActionSheet extends StatefulWidget {
  const _TaskActionSheet({required this.task, required this.mode});
  final Map<String, dynamic> task;
  final String mode; // edit | complete | reject
  @override
  State<_TaskActionSheet> createState() => _TaskActionSheetState();
}

class _TaskActionSheetState extends State<_TaskActionSheet> {
  late final _title = TextEditingController(text: '${widget.task['title'] ?? ''}');
  late final _desc = TextEditingController(text: '${widget.task['description'] ?? ''}');
  final _note = TextEditingController();
  final _reason = TextEditingController();
  late String _priority = ['low', 'medium', 'high'].contains('${widget.task['task_priority']}') ? '${widget.task['task_priority']}' : 'medium';
  late DateTime? _due = DateTime.tryParse('${widget.task['at'] ?? ''}')?.toLocal();
  late final DateTime? _dueOrig = _due;
  String? _err;
  bool get _reject => widget.mode == 'reject';
  bool get _edit => widget.mode == 'edit';

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _note.dispose();
    _reason.dispose();
    super.dispose();
  }

  String _fmt(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} ${time12(d.toIso8601String())}';

  Future<void> _pickDue() async {
    final base = _due ?? DateTime.now();
    final d = await showDatePicker(context: context, initialDate: base, firstDate: DateTime.now().subtract(const Duration(days: 365)), lastDate: DateTime.now().add(const Duration(days: 730)));
    if (d == null || !mounted) return;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(base));
    if (t == null) return;
    setState(() => _due = DateTime(d.year, d.month, d.day, t.hour, t.minute));
  }

  void _submit() {
    final t = widget.task;
    if (_edit) {
      if (_title.text.trim().isEmpty) return setState(() => _err = 'Title is required.');
      final patch = <String, dynamic>{
        if (_title.text.trim() != '${t['title'] ?? ''}') 'title': _title.text.trim(),
        if (_desc.text.trim() != '${t['description'] ?? ''}') 'description': _desc.text.trim(),
        if (_priority != '${t['task_priority']}') 'priority': _priority,
        if (_due != null && _due != _dueOrig) 'due_at': _due!.toIso8601String(),
      };
      if (patch.isEmpty) return Navigator.pop(context);
      return Navigator.pop(context, {'action': 'edit', 'patch': patch});
    }
    if (_reject && _reason.text.trim().isEmpty) return setState(() => _err = 'Give a reason for rejecting.');
    Navigator.pop(context, {
      'action': _reject ? 'rejected' : 'completed',
      'patch': {'status': _reject ? 'cancelled' : 'done', if (_reject) 'cancel_reason': _reason.text.trim()},
      'note': _note.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 10);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_edit ? 'Edit task' : _reject ? 'Reject task' : 'Complete task', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            Text('${widget.task['title'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: Color(0xFF5B5A6B))),
            gap,
            if (_edit) ...[
              TextField(controller: _title, decoration: const InputDecoration(labelText: 'Title', isDense: true, border: OutlineInputBorder())),
              gap,
              TextField(controller: _desc, maxLines: 3, decoration: const InputDecoration(labelText: 'Description', isDense: true, border: OutlineInputBorder())),
              gap,
              Row(children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _priority,
                    decoration: const InputDecoration(labelText: 'Priority', isDense: true, border: OutlineInputBorder()),
                    items: [for (final p in const ['low', 'medium', 'high']) DropdownMenuItem(value: p, child: Text(p[0].toUpperCase() + p.substring(1)))],
                    onChanged: (v) => setState(() => _priority = v ?? _priority),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.event_rounded, size: 18),
                    label: Text(_due == null ? 'Due date' : _fmt(_due!), overflow: TextOverflow.ellipsis),
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                    onPressed: _pickDue,
                  ),
                ),
              ]),
            ] else if (_reject)
              TextField(controller: _reason, autofocus: true, maxLines: 3, maxLength: 200, decoration: const InputDecoration(labelText: 'Why is it rejected? *', isDense: true, border: OutlineInputBorder()))
            else
              TextField(controller: _note, autofocus: true, maxLines: 3, decoration: const InputDecoration(labelText: 'Completion note (saved on the lead)', isDense: true, border: OutlineInputBorder())),
            if (_err != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(_err!, style: const TextStyle(color: Color(0xFFB42318), fontSize: 12))),
            gap,
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel'))),
              const SizedBox(width: 10),
              Expanded(child: FilledButton(onPressed: _submit, style: _reject ? FilledButton.styleFrom(backgroundColor: const Color(0xFFB42318)) : null, child: Text(_edit ? 'Save' : _reject ? 'Reject task' : 'Complete task'))),
            ]),
          ]),
        ),
      ),
    );
  }
}
