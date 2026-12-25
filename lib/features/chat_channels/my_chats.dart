import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:unichat_mobile_app/core/widgets/app_empty_state.dart';
import 'package:unichat_mobile_app/features/instagram/presentation/pages/instagram_inbox_page.dart';
import 'package:unichat_mobile_app/core/utils/message_label.dart';
import 'package:unichat_mobile_app/features/chat_channels/wa_style.dart';
import 'package:unichat_mobile_app/features/modules/_shared.dart';
import 'package:unichat_mobile_app/features/wa_agent/presentation/pages/widget_chats_page.dart';
import 'package:unichat_mobile_app/features/wa_cloud/presentation/pages/wa_cloud_inbox_page.dart';

/// "My chats" per channel — only the conversations assigned to the signed-in person. Feeds the round icons on the Sales home
/// (WA Cloud, WA Chat, Instagram, Messenger, Web widget): each shows how many are assigned to me; tapping opens the list directly when
/// the channel has one number / account / widget, and a list of them (with each one's count) when it has several.

class ChatChannel {
  const ChatChannel(this.key, this.label, this.total, this.sources);
  final String key;
  final String label;
  final int total;
  final List<ChatSource> sources;
}

class ChatSource {
  const ChatSource(this.id, this.label, this.count);
  final int id;
  final String label;
  final int count;
}

final myChatChannelsProvider = FutureProvider.autoDispose<Map<String, ChatChannel>>((ref) async {
  final res = await Api.raw.get('/chat-channels/mine');
  final out = <String, ChatChannel>{};
  for (final c in ((res.data as Map)['channels'] as List? ?? const []).whereType<Map>()) {
    out['${c['key']}'] = ChatChannel(
      '${c['key']}',
      '${c['label']}',
      (c['total'] as num?)?.toInt() ?? 0,
      [for (final s in (c['sources'] as List? ?? const []).whereType<Map>()) ChatSource((s['id'] as num?)?.toInt() ?? 0, '${s['label']}', (s['count'] as num?)?.toInt() ?? 0)],
    );
  }
  return out;
});

/// Icon / colour per channel.
({IconData icon, Color color}) channelStyle(String key) => switch (key) {
      'wa_cloud' => (icon: Icons.cloud_done_rounded, color: const Color(0xFF16A34A)),
      'wa_chat' => (icon: Icons.chat_rounded, color: const Color(0xFF22C55E)),
      'instagram' => (icon: Icons.camera_alt_rounded, color: const Color(0xFFE1306C)),
      'messenger' => (icon: Icons.messenger_rounded, color: const Color(0xFF0084FF)),
      _ => (icon: Icons.web_rounded, color: const Color(0xFF6366F1)),
    };

/// Tap on a channel's round icon: one source → straight to its chats; several → pick the number / account / widget first.
Future<void> openChannel(BuildContext context, WidgetRef ref, String key) async {
  if (key == 'widget') {
    // the website-chats screen lists every widget's chats (not just those with a lead assigned to me), with All chats / Assigned to me tabs
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WidgetChatsPage()));
    return;
  }
  Map<String, ChatChannel> data;
  try {
    data = await ref.refresh(myChatChannelsProvider.future);
  } catch (e) {
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
    return;
  }
  final ch = data[key];
  if (ch == null || !context.mounted) return;
  if (ch.sources.length > 1) {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => _SourcesPage(channel: ch)));
  } else {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => MyChatsPage(channel: ch, source: ch.sources.isEmpty ? null : ch.sources.first)));
  }
}

/// Several numbers / accounts / widgets: each with how many chats are assigned to me.
class _SourcesPage extends StatelessWidget {
  const _SourcesPage({required this.channel});
  final ChatChannel channel;

  @override
  Widget build(BuildContext context) {
    final st = channelStyle(channel.key);
    return Scaffold(
      appBar: AppBar(title: Text('${channel.label} — ${channel.total} assigned to me')),
      body: ListView.separated(
        itemCount: channel.sources.length,
        separatorBuilder: (_, __) => const Divider(height: 1, indent: 72),
        itemBuilder: (_, i) {
          final s = channel.sources[i];
          return ListTile(
            leading: CircleAvatar(backgroundColor: st.color.withValues(alpha: 0.12), child: Icon(st.icon, color: st.color, size: 20)),
            title: Text(s.label, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text('${s.count} assigned to me'),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(color: st.color, borderRadius: BorderRadius.circular(12)),
              child: Text('${s.count}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
            ),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => MyChatsPage(channel: channel, source: s))),
          );
        },
      ),
    );
  }
}

/// The chats assigned to me on one channel (and, when it has several, one number / account / widget).
class MyChatsPage extends ConsumerStatefulWidget {
  const MyChatsPage({super.key, required this.channel, this.source});
  final ChatChannel channel;
  final ChatSource? source;
  @override
  ConsumerState<MyChatsPage> createState() => _MyChatsPageState();
}

class _MyChatsPageState extends ConsumerState<MyChatsPage> {
  List<Map<String, dynamic>>? _rows;
  String? _error;
  final _search = TextEditingController();
  bool _allChats = false;   // WA Cloud only: false = assigned to me, true = every chat I may see
  String _sub = 'all';      // WA Cloud status tab: all · unread · unassigned (All chats only) · read · closed
  Map<String, dynamic> _stateCounts = {};
  Map<String, dynamic> _counts = {};
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  Timer? _debounce;
  String _sort = 'new';       // new · old · name · unread — applied on the phone to what the server sent
  bool _unreadOnly = false;   // Instagram / Messenger: the Unread pill (WA Cloud asks the server for state=unread instead)

  String get _key => widget.channel.key;
  int? get _sid => widget.source?.id;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _maps(dynamic v) => (v as List? ?? const []).whereType<Map>().map((e) => e.cast<String, dynamic>()).toList();

  Future<void> _load() async {
    final q = _search.text.trim();
    try {
      List<Map<String, dynamic>> rows;
      switch (_key) {
        case 'wa_cloud':
          final r = await Api.raw.get('/conversations', queryParameters: {if (!_allChats) 'mine': 1, if (_sub == 'unassigned' && _allChats) 'unassigned': 1, if (_sub == 'starred') 'starred': 1, if (_sub == 'unread' || _sub == 'read' || _sub == 'closed') 'state': _sub, 'per_page': 100, if (_sid != null && _sid! > 0) 'wa_phone_number_id': _sid, if (q.isNotEmpty) 'search': q});
          rows = _maps((r.data as Map)['conversations']);
          final body = r.data as Map;
          if (body['state_counts'] is Map) _stateCounts = Map<String, dynamic>.from(body['state_counts'] as Map);
          if (body['counts'] is Map) _counts = Map<String, dynamic>.from(body['counts'] as Map);
        case 'wa_chat':
          final r = await Api.raw.get('/chat-channels/wa-chat', queryParameters: {if (_sid != null) 'session': _sid, if (q.isNotEmpty) 'q': q});
          rows = _maps((r.data as Map)['data']);
        case 'instagram' || 'messenger':
          final r = await Api.raw.get('/instagram/conversations', queryParameters: {if (!_allChats) 'mine': 1, 'channel': _key == 'messenger' ? 'facebook' : 'instagram', if (_sid != null && _sid! > 0) 'account_id': _sid});
          rows = _maps((r.data as Map)['data']);
        default:
          if (_sid == null) {
            rows = [];
          } else {
            final r = await Api.raw.get('/widgets/$_sid/conversations', queryParameters: {if (!_allChats) 'mine': 1});
            rows = _maps((r.data as Map)['data']);
          }
      }
      if (q.isNotEmpty && (_key == 'instagram' || _key == 'messenger' || _key == 'widget')) {
        final t = q.toLowerCase();
        rows = rows.where((r) => '${r['participant_username'] ?? ''}${r['visitor_name'] ?? ''}${r['visitor_phone'] ?? ''}'.toLowerCase().contains(t)).toList();
      }
      if (_unreadOnly && _key != 'wa_cloud') rows = rows.where((r) => _fields(r).unread > 0).toList();
      rows = _sorted(rows);
      if (mounted) setState(() { _rows = rows; _error = null; });
    } catch (e) {
      if (mounted) setState(() => _error = apiErrorMessage(e));
    }
  }

  /// When this chat last moved (every channel names it differently).
  DateTime _ts(Map<String, dynamic> r) {
    for (final k in ['last_message_at', 'last_activity_at', 'updated_at', 'created_at']) {
      final d = DateTime.tryParse('${r[k] ?? ''}');
      if (d != null) return d;
    }
    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  List<Map<String, dynamic>> _sorted(List<Map<String, dynamic>> rows) {
    final out = [...rows];
    switch (_sort) {
      case 'old':
        out.sort((a, b) => _ts(a).compareTo(_ts(b)));
      case 'name':
        out.sort((a, b) => _fields(a).title.toLowerCase().compareTo(_fields(b).title.toLowerCase()));
      case 'unread':
        out.sort((a, b) {
          final c = _fields(b).unread.compareTo(_fields(a).unread);
          return c != 0 ? c : _ts(b).compareTo(_ts(a));
        });
      default:
        out.sort((a, b) => _ts(b).compareTo(_ts(a)));
    }
    return out;
  }

  ({String title, String sub, int unread, String at}) _fields(Map<String, dynamic> r) {
    switch (_key) {
      case 'wa_cloud':
        final last = r['last_message'] is Map ? (r['last_message'] as Map).cast<String, dynamic>() : const <String, dynamic>{};
        // the last message's text — `content` is a map ({body: …}), never print it raw
        String lastText() {
          final c = last['content'];
          if (c is Map) {
            final b = c['body'] ?? c['text'] ?? c['caption'];
            if (b != null && '$b'.isNotEmpty) return '$b';
            if (c['template'] != null) return '[Template] ${c['template']}';
          } else if (c != null && '$c'.isNotEmpty) {
            return '$c';
          }
          final t = str(last['body'] ?? last['text']);
          if (t.isNotEmpty) return t;
          final type = str(last['type']);
          return messageTypeLabel(type);
        }
        final nm = str(r['contact_name']).isNotEmpty ? str(r['contact_name']) : (r['contact'] is Map ? str((r['contact'] as Map)['name']) : '');
        final ph = str(r['phone']);
        return (
          title: nm.isEmpty ? ph : (ph.isEmpty || nm == ph ? nm : '$nm · $ph'),
          sub: lastText(),
          unread: (r['unread_count'] as num?)?.toInt() ?? 0,
          at: when(r['last_message_at']),
        );
      case 'wa_chat':
        return (title: str(r['name']), sub: '${str(r['phone'])} · ${str(r['stage']).replaceAll('_', ' ')}', unread: 0, at: when(r['updated_at']));
      case 'instagram' || 'messenger':
        return (title: str(r['participant_username'] ?? r['participant_id'], 'Conversation'), sub: str(r['last_message_preview']), unread: (r['unread_count'] as num?)?.toInt() ?? 0, at: when(r['last_message_at']));
      default:
        final who = str(r['visitor_name']).isNotEmpty ? str(r['visitor_name']) : str(r['visitor_phone'] ?? r['visitor_email'], 'Visitor');
        return (title: who, sub: [str(r['visitor_phone']), str(r['visitor_email']), str(r['status'])].where((e) => e.isNotEmpty).join(' · '), unread: 0, at: when(r['last_message_at']));
    }
  }

  void _open(Map<String, dynamic> r) {
    switch (_key) {
      case 'wa_cloud':
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => WaCloudThreadPage(conversation: r)));
      case 'wa_chat':
        context.push('/lead-detail/${r['id']}');
      case 'instagram' || 'messenger':
        const InstagramInboxPage().openConversation(context, ref, r);
      default:
        final lead = r['lead_id'] ?? (r['lead'] is Map ? (r['lead'] as Map)['id'] : null);
        if (lead != null) context.push('/lead-detail/$lead');
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = channelStyle(_key);
    final title = widget.source == null || widget.channel.sources.length <= 1 ? widget.channel.label : '${widget.channel.label} · ${widget.source!.label}';
    final canScope = _key != 'wa_chat'; // WA Chat only ever lists my leads
    final filters = (canScope && _allChats ? 1 : 0) + (_sort != 'new' ? 1 : 0);

    // the pills under the search bar: WA Cloud has its status tabs with counts; Instagram / Messenger have Unread; the others have none
    List<String> pills = const [];
    int pillIndex = 0;
    ValueChanged<int> onPill = (_) {};
    if (_key == 'wa_cloud') {
      final keys = ['all', 'unread', if (_allChats) 'unassigned', 'starred', 'read', 'closed'];
      String label(String k) {
        final n = k == 'unassigned' ? _counts['unassigned'] : k == 'starred' ? _counts['starred'] : _stateCounts[k];
        final name = {'all': 'All', 'unread': 'Unread', 'unassigned': 'Unassigned', 'starred': 'Starred', 'read': 'Read', 'closed': 'Closed'}[k]!;
        return n == null ? name : '$name $n';
      }
      pills = [for (final k in keys) label(k)];
      pillIndex = keys.indexOf(_sub).clamp(0, keys.length - 1);
      onPill = (i) { setState(() { _sub = keys[i]; _rows = null; }); _load(); };
    } else if (_key == 'instagram' || _key == 'messenger') {
      pills = const ['All', 'Unread'];
      pillIndex = _unreadOnly ? 1 : 0;
      onPill = (i) { setState(() { _unreadOnly = i == 1; _rows = null; }); _load(); };
    }

    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        title: Text(title, style: TextStyle(fontWeight: FontWeight.w800, color: st.color)),
        actions: [
          IconButton(
            tooltip: 'Filter and sort',
            onPressed: () => _scaffoldKey.currentState?.openEndDrawer(),
            icon: Badge(isLabelVisible: filters > 0, label: Text('$filters'), child: const Icon(Icons.tune_rounded)),
          ),
        ],
      ),
      endDrawer: _ChatFilterDrawer(
        canScope: canScope,
        allChats: _allChats,
        sort: _sort,
        onApply: (all, sort) {
          setState(() {
            _allChats = all;
            _sort = sort;
            if (!all && _sub == 'unassigned') _sub = 'all';
            _rows = null;
          });
          _load();
        },
      ),
      body: Column(children: [
        WaSearchBar(
          controller: _search,
          hint: 'Search name or number',
          onChanged: (_) {
            _debounce?.cancel();
            _debounce = Timer(const Duration(milliseconds: 350), _load);   // live: the list follows what is typed
          },
        ),
        if (pills.isNotEmpty) WaPills(labels: pills, index: pillIndex, onChanged: onPill),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Align(alignment: Alignment.centerLeft, child: Text(canScope && _allChats ? 'Every chat you can see' : 'Only chats assigned to me', style: TextStyle(fontSize: 11.5, color: context.mutedColor))),
        ),
        Expanded(
          child: _error != null
              ? Center(child: Text(_error!))
              : _rows == null
                  ? const Center(child: CircularProgressIndicator())
                  : _rows!.isEmpty
                      ? AppEmptyState(icon: Icons.forum_outlined, title: _search.text.trim().isNotEmpty ? 'No matches' : 'No chats', subtitle: _search.text.trim().isNotEmpty ? 'No chat matches "${_search.text.trim()}".' : (canScope && _allChats ? 'There are no chats here yet.' : 'Nothing is assigned to you here.'))
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView.builder(
                            itemCount: _rows!.length,
                            itemBuilder: (_, i) {
                              final f = _fields(_rows![i]);
                              return WaChatTile(
                                title: f.title,
                                subtitle: f.sub,
                                time: f.at,
                                unread: f.unread,
                                starred: _rows![i]['starred'] == true,
                                color: st.color,
                                onTap: () => _open(_rows![i]),
                              );
                            },
                          ),
                        ),
        ),
      ]),
    );
  }
}

/// The right-hand filter drawer: which chats (all I can see / assigned to me) and the order. Nothing changes until Apply.
class _ChatFilterDrawer extends StatefulWidget {
  const _ChatFilterDrawer({required this.canScope, required this.allChats, required this.sort, required this.onApply});
  final bool canScope, allChats;
  final String sort;
  final void Function(bool allChats, String sort) onApply;
  @override
  State<_ChatFilterDrawer> createState() => _ChatFilterDrawerState();
}

class _ChatFilterDrawerState extends State<_ChatFilterDrawer> {
  late bool _all = widget.allChats;
  late String _sort = widget.sort;

  Widget _title(String t) => Padding(padding: const EdgeInsets.only(top: 18, bottom: 8), child: Text(t, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)));

  @override
  Widget build(BuildContext context) => Drawer(
        child: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 4, 0),
              child: Row(children: [
                const Expanded(child: Text('Filter and sort', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
                IconButton(onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close_rounded)),
              ]),
            ),
            Expanded(
              child: ListView(padding: const EdgeInsets.symmetric(horizontal: 16), children: [
                if (widget.canScope) ...[
                  _title('Show'),
                  SegmentedButton<bool>(
                    segments: const [ButtonSegment(value: false, label: Text('Assigned to me')), ButtonSegment(value: true, label: Text('All chats'))],
                    selected: {_all},
                    onSelectionChanged: (v) => setState(() => _all = v.first),
                  ),
                ],
                _title('Sort by'),
                Wrap(spacing: 6, runSpacing: 4, children: [
                  for (final (k, label) in const [('new', 'Newest first'), ('old', 'Oldest first'), ('name', 'Name A–Z'), ('unread', 'Unread first')])
                    ChoiceChip(label: Text(label), selected: _sort == k, visualDensity: VisualDensity.compact, onSelected: (_) => setState(() => _sort = k)),
                ]),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(children: [
                Expanded(child: OutlinedButton(onPressed: () => setState(() { _all = false; _sort = 'new'; }), child: const Text('Reset'))),
                const SizedBox(width: 10),
                Expanded(child: FilledButton(onPressed: () { widget.onApply(_all, _sort); Navigator.of(context).pop(); }, child: const Text('Apply'))),
              ]),
            ),
          ]),
        ),
      );
}
