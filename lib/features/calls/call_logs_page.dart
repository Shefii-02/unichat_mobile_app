import 'package:unichat_mobile_app/core/utils/dial.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:unichat_mobile_app/core/api/leads_api.dart';
import 'package:unichat_mobile_app/core/constants/app_colors.dart';
import 'package:unichat_mobile_app/core/permissions/permission_guard.dart';
import 'package:unichat_mobile_app/core/widgets/app_empty_state.dart';
import 'package:unichat_mobile_app/features/modules/_shared.dart';
import 'package:url_launcher/url_launcher.dart';

/// Calls logged on leads. On the page: search and the four direction chips (All · Incoming · Outgoing · Missed · Received, each with its count).
/// The filter button opens a drawer from the right: date range, outcome, and (for people who may) mine / whole team — applied with Apply.
/// The list loads a page at a time (GET /leads/call-logs?page=&per_page=) with "Load more". Swiping a row right calls, left opens WhatsApp;
/// the + button at the bottom logs a new call on any lead.
class CallLogsPage extends StatefulWidget {
  const CallLogsPage({super.key, this.direction, this.today = false});
  /// Opens with this direction picked (incoming | outgoing | missed | received) and/or only today's calls — the Sales home's Called card and round icons use it.
  final String? direction;
  final bool today;
  @override
  State<CallLogsPage> createState() => _CallLogsPageState();
}

class _CallLogsPageState extends State<CallLogsPage> {
  static const _pageSize = 30;
  static const _outcomes = ['connected', 'not_reachable', 'callback', 'interested', 'not_interested', 'wrong_number'];

  final _scaffoldKey = GlobalKey<ScaffoldState>();
  List<Map<String, dynamic>> _rows = [];
  Map<String, dynamic> _counts = {};
  bool _loading = true, _loadingMore = false, _more = false;
  int _page = 1;
  int _seq = 0; // a slow answer for a filter the person already left must not overwrite the list
  String? _error;
  String _dir = 'all'; // all | incoming | outgoing | missed | received
  String? _outcome;
  DateTimeRange? _range;
  bool _team = false;
  String _q = '';
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _dir = widget.direction ?? 'all';
    if (widget.today) {
      final n = DateTime.now();
      _range = DateTimeRange(start: DateTime(n.year, n.month, n.day), end: n);
    }
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  String _day(DateTime x) => x.toIso8601String().substring(0, 10);

  /// How many drawer filters are on (shown on the filter button).
  int get _drawerFilters => (_range != null ? 1 : 0) + (_outcome != null ? 1 : 0) + (_team ? 1 : 0);

  Future<void> _load({bool more = false}) async {
    final mine = more ? _seq : ++_seq;
    final page = more ? _page + 1 : 1;
    setState(() {
      if (more) {
        _loadingMore = true;
      } else {
        _loading = true;
      }
    });
    try {
      final res = await Api.raw.get('/leads/call-logs', queryParameters: {
        'page': page,
        'per_page': _pageSize,
        if (_dir == 'incoming' || _dir == 'outgoing' || _dir == 'missed') 'direction': _dir,
        if (_dir == 'received') 'status': 'received',
        if (_outcome != null) 'outcome': _outcome,
        if (_range != null) 'from': _day(_range!.start),
        if (_range != null) 'to': _day(_range!.end),
        if (_team) 'scope': 'all',
        if (_q.isNotEmpty) 'q': _q,
      });
      final d = res.data as Map;
      if (!mounted || mine != _seq) return;
      final rows = ((d['data'] as List?) ?? const []).whereType<Map>().map((e) => e.cast<String, dynamic>()).toList();
      setState(() {
        _rows = more ? [..._rows, ...rows] : rows;
        _more = d['has_more'] == true;
        _page = page;
        _counts = (d['counts'] as Map?)?.cast<String, dynamic>() ?? {};
        _error = null;
      });
    } catch (e) {
      if (mounted && mine == _seq) setState(() => _error = apiErrorMessage(e));
    } finally {
      if (mounted && mine == _seq) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  void _set(VoidCallback f) {
    setState(f);
    _load();
  }

  ({IconData icon, Color color, String label}) _kind(Map<String, dynamic> a) {
    switch ('${a['direction']}') {
      case 'incoming':
        return (icon: Icons.call_received_rounded, color: const Color(0xFF16A34A), label: 'Incoming');
      case 'missed':
        return (icon: Icons.call_missed_rounded, color: const Color(0xFFDC2626), label: 'Missed');
      default:
        return (icon: Icons.call_made_rounded, color: const Color(0xFF2563EB), label: 'Outgoing');
    }
  }

  /// Opens the dialer or WhatsApp on the number of this call.
  Future<void> _open(Map<String, dynamic> a, {required bool whatsapp}) async {
    final digits = str(a['contact_phone']).replaceAll(RegExp(r'[^0-9+]'), '');
    if (digits.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No phone number on this lead.')));
      return;
    }
    final uri = whatsapp ? Uri.parse('https://wa.me/${digits.replaceAll('+', '')}') : Uri.parse(dialUrl(digits));
    await launchUrl(uri, mode: whatsapp ? LaunchMode.externalApplication : LaunchMode.platformDefault);
  }

  @override
  Widget build(BuildContext context) {
    if (!PermissionGuard.can('leads.view')) {
      return Scaffold(appBar: AppBar(title: const Text('Call logs')), body: const Center(child: Text("You don't have access to this section")));
    }
    final chips = <(String, String, int?)>[
      ('all', 'All', _counts['all'] as int?),
      ('incoming', 'Incoming', _counts['incoming'] as int?),
      ('outgoing', 'Outgoing', _counts['outgoing'] as int?),
      ('missed', 'Missed', _counts['missed'] as int?),
      ('received', 'Received', _counts['received'] as int?),
    ];

    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        title: const Text('Call logs'),
        actions: [
          IconButton(
            tooltip: 'Filter',
            onPressed: () => _scaffoldKey.currentState?.openEndDrawer(),
            icon: Badge(isLabelVisible: _drawerFilters > 0, label: Text('$_drawerFilters'), child: const Icon(Icons.tune_rounded)),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(heroTag: null, 
        tooltip: 'New call log',
        onPressed: () async {
          if (await showNewCallLogSheet(context) && mounted) _load();
        },
        child: const Icon(Icons.add_rounded),
      ),
      endDrawer: _CallFilterDrawer(
        range: _range,
        outcome: _outcome,
        team: _team,
        canTeam: PermissionGuard.can('leads.view_all'),
        outcomes: _outcomes,
        onApply: (range, outcome, team) => _set(() {
          _range = range;
          _outcome = outcome;
          _team = team;
        }),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: TextField(
            decoration: const InputDecoration(hintText: 'Search name or number…', prefixIcon: Icon(Icons.search, color: AppColors.textLight), isDense: true),
            onChanged: (v) {
              _debounce?.cancel();
              _debounce = Timer(const Duration(milliseconds: 350), () => _set(() => _q = v.trim()));
            },
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(children: [
            for (final (k, label, n) in chips)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(label: Text(n == null ? label : '$label · $n'), selected: _dir == k, onSelected: (_) => _set(() => _dir = k), visualDensity: VisualDensity.compact),
              ),
          ]),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: _error != null && _rows.isEmpty
              ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text(_error!), TextButton(onPressed: _load, child: const Text('Retry'))]))
              : _loading && _rows.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : _rows.isEmpty
                      ? const AppEmptyState(icon: Icons.call_outlined, title: 'No calls', subtitle: 'No calls match these filters.')
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView.separated(
                            itemCount: _rows.length + (_more ? 1 : 0),
                            separatorBuilder: (_, __) => const Divider(height: 1, indent: 68),
                            itemBuilder: (_, i) {
                              if (i == _rows.length) {
                                return Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                  child: Center(child: TextButton(onPressed: _loadingMore ? null : () => _load(more: true), child: Text(_loadingMore ? 'Loading…' : 'Load more'))),
                                );
                              }
                              final a = _rows[i];
                              final k = _kind(a);
                              final at = DateTime.tryParse(str(a['happened_at']))?.toLocal();
                              final secs = int.tryParse('${a['duration_seconds'] ?? ''}') ?? 0;
                              final outcome = str(a['outcome']).replaceAll('_', ' ');
                              final name = str(a['contact_name']).isEmpty ? str(a['contact_phone']) : str(a['contact_name']);
                              final tile = ListTile(
                                onTap: () => a['lead_id'] == null ? null : context.push('/lead-detail/${a['lead_id']}'),
                                leading: CircleAvatar(backgroundColor: k.color.withValues(alpha: 0.12), child: Icon(k.icon, color: k.color, size: 20)),
                                title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w700, color: a['direction'] == 'missed' ? const Color(0xFFDC2626) : null)),
                                subtitle: Text(
                                  [k.label, if (outcome.isNotEmpty) outcome, if (secs > 0) '${secs ~/ 60}m ${secs % 60}s', if (_team && str(a['by']).isNotEmpty) 'by ${a['by']}'].join(' · '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: Text(
                                  at == null ? '' : '${at.day}/${at.month}\n${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}',
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                ),
                              );
                              // swipe right = Call, swipe left = WhatsApp (the same two actions as the buttons); the row always springs back
                              return Dismissible(
                                key: ValueKey('call-${a['id']}'),
                                dismissThresholds: const {DismissDirection.startToEnd: 0.3, DismissDirection.endToStart: 0.3},
                                background: const _SwipeHint(icon: Icons.call_rounded, label: 'Call', color: Color(0xFF2563EB), alignment: Alignment.centerLeft),
                                secondaryBackground: const _SwipeHint(icon: Icons.chat_rounded, label: 'WhatsApp', color: Color(0xFF25A35A), alignment: Alignment.centerRight),
                                confirmDismiss: (dir) async {
                                  _open(a, whatsapp: dir == DismissDirection.endToStart);
                                  return false;
                                },
                                child: tile,
                              );
                            },
                          ),
                        ),
        ),
      ]),
    );
  }
}

/// The right-hand filter drawer. It works on its own copy of the filters; nothing changes on the page until Apply.
class _CallFilterDrawer extends StatefulWidget {
  const _CallFilterDrawer({required this.range, required this.outcome, required this.team, required this.canTeam, required this.outcomes, required this.onApply});
  final DateTimeRange? range;
  final String? outcome;
  final bool team, canTeam;
  final List<String> outcomes;
  final void Function(DateTimeRange? range, String? outcome, bool team) onApply;

  @override
  State<_CallFilterDrawer> createState() => _CallFilterDrawerState();
}

class _CallFilterDrawerState extends State<_CallFilterDrawer> {
  late DateTimeRange? _range = widget.range;
  late String? _outcome = widget.outcome;
  late bool _team = widget.team;

  String _d(DateTime x) => '${x.day}/${x.month}/${x.year % 100}';

  DateTimeRange _lastDays(int back) {
    final now = DateTime.now();
    return DateTimeRange(start: DateTime(now.year, now.month, now.day).subtract(Duration(days: back)), end: now);
  }

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final r = await showDateRangePicker(context: context, firstDate: DateTime(now.year - 2), lastDate: now, initialDateRange: _range, helpText: 'Calls from — to');
    if (r != null) setState(() => _range = r);
  }

  Widget _title(String t) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 8),
        child: Text(t, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
      );

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 4, 0),
            child: Row(children: [
              const Expanded(child: Text('Filters', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
              IconButton(onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close_rounded)),
            ]),
          ),
          Expanded(
            child: ListView(padding: const EdgeInsets.symmetric(horizontal: 16), children: [
              _title('Calls from — to'),
              OutlinedButton.icon(
                onPressed: _pickRange,
                icon: const Icon(Icons.date_range_rounded, size: 18),
                label: Text(_range == null ? 'Pick dates' : '${_d(_range!.start)} – ${_d(_range!.end)}'),
              ),
              const SizedBox(height: 8),
              Wrap(spacing: 6, children: [
                for (final (label, back) in [('Today', 0), ('7 days', 6), ('30 days', 29)])
                  ActionChip(label: Text(label), visualDensity: VisualDensity.compact, onPressed: () => setState(() => _range = _lastDays(back))),
                if (_range != null) ActionChip(label: const Text('Any date'), visualDensity: VisualDensity.compact, onPressed: () => setState(() => _range = null)),
              ]),
              _title('Outcome'),
              Wrap(spacing: 6, runSpacing: 4, children: [
                ChoiceChip(label: const Text('Any'), selected: _outcome == null, onSelected: (_) => setState(() => _outcome = null), visualDensity: VisualDensity.compact),
                for (final o in widget.outcomes)
                  ChoiceChip(label: Text(o.replaceAll('_', ' ')), selected: _outcome == o, onSelected: (_) => setState(() => _outcome = o), visualDensity: VisualDensity.compact),
              ]),
              if (widget.canTeam) ...[
                _title('Show calls of'),
                SegmentedButton<bool>(
                  segments: const [ButtonSegment(value: false, label: Text('Mine')), ButtonSegment(value: true, label: Text('Whole team'))],
                  selected: {_team},
                  onSelectionChanged: (s) => setState(() => _team = s.first),
                ),
              ],
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => setState(() {
                    _range = null;
                    _outcome = null;
                    _team = false;
                  }),
                  child: const Text('Reset'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: () {
                    widget.onApply(_range, _outcome, _team);
                    Navigator.of(context).pop();
                  },
                  child: const Text('Apply'),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// What shows behind a call row while it is swiped.
class _SwipeHint extends StatelessWidget {
  const _SwipeHint({required this.icon, required this.label, required this.color, required this.alignment});
  final IconData icon;
  final String label;
  final Color color;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => Container(
        color: color,
        alignment: alignment,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: Colors.white),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        ]),
      );
}

/// "New call log": pick a lead, say which way the call went and how it ended, add a note and an optional next follow-up.
/// Saved with POST /leads/{lead}/activities (kind call), the same call the lead page's "Log call outcome" uses. Returns true when a call was logged.
Future<bool> showNewCallLogSheet(BuildContext context) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => Padding(padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom), child: const _NewCallLog()),
  );
  return saved == true;
}

class _NewCallLog extends StatefulWidget {
  const _NewCallLog();
  @override
  State<_NewCallLog> createState() => _NewCallLogState();
}

class _NewCallLogState extends State<_NewCallLog> {
  static const _outcomes = ['connected', 'not_reachable', 'callback', 'interested', 'not_interested', 'wrong_number'];
  final _search = TextEditingController();
  final _minutes = TextEditingController();
  final _notes = TextEditingController();
  Timer? _debounce;
  List<Map<String, dynamic>> _found = [];
  bool _searching = false, _saving = false;
  Map<String, dynamic>? _lead;
  String _direction = 'outgoing';
  String? _outcome;
  DateTime? _next;
  String? _error;

  @override
  void initState() {
    super.initState();
    _find('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _minutes.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _find(String q) async {
    setState(() => _searching = true);
    try {
      final res = await LeadsApi.list({'page': 1, 'per_page': 15, if (q.trim().isNotEmpty) 'search': q.trim()});
      if (!mounted || q != _search.text.trim()) return; // an older answer
      setState(() => _found = ((res['data'] as List?) ?? const []).whereType<Map>().map((e) => e.cast<String, dynamic>()).toList());
    } catch (e) {
      if (mounted) setState(() => _error = apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  String _name(Map<String, dynamic> l) {
    final c = (l['contact'] as Map?)?.cast<String, dynamic>() ?? const <String, dynamic>{};
    final n = str(c['name']);
    return n.isEmpty ? str(c['phone']) : n;
  }

  Future<void> _pickNext() async {
    final d = await showDatePicker(context: context, initialDate: DateTime.now().add(const Duration(days: 1)), firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 730)));
    if (d == null || !mounted) return;
    final t = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 10, minute: 0));
    if (t == null) return;
    setState(() => _next = DateTime(d.year, d.month, d.day, t.hour, t.minute));
  }

  Future<void> _save() async {
    if (_lead == null) {
      setState(() => _error = 'Pick the lead this call was with.');
      return;
    }
    final mins = int.tryParse(_minutes.text.trim());
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await LeadsApi.addActivity(_lead!['id'], data: {
        'kind': 'call',
        'direction': _direction,
        if (_outcome != null) 'outcome': _outcome,
        if (mins != null && mins > 0) 'duration_seconds': mins * 60,
        if (_notes.text.trim().isNotEmpty) 'notes': _notes.text.trim(),
        if (_next != null) 'next_follow_up_at': _next!.toIso8601String(),
      });
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = apiErrorMessage(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('New call log', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          if (_lead == null) ...[
            TextField(
              controller: _search,
              decoration: const InputDecoration(hintText: 'Find the lead: name or number…', prefixIcon: Icon(Icons.search, color: AppColors.textLight), isDense: true),
              onChanged: (v) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 350), () => _find(v));
              },
            ),
            const SizedBox(height: 6),
            if (_searching) const LinearProgressIndicator(minHeight: 2),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 240),
              child: _found.isEmpty && !_searching
                  ? const Padding(padding: EdgeInsets.all(16), child: Center(child: Text('No leads found.')))
                  : ListView(shrinkWrap: true, children: [
                      for (final l in _found)
                        ListTile(
                          dense: true,
                          title: Text(_name(l), maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text(str((l['contact'] as Map?)?['phone']), maxLines: 1),
                          trailing: Text(str(l['stage']).replaceAll('_', ' '), style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                          onTap: () => setState(() => _lead = l),
                        ),
                    ]),
            ),
          ] else ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(child: Icon(Icons.person_rounded)),
              title: Text(_name(_lead!), style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(str((_lead!['contact'] as Map?)?['phone'])),
              trailing: TextButton(onPressed: () => setState(() => _lead = null), child: const Text('Change')),
            ),
            const Text('Call', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
            const SizedBox(height: 6),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'outgoing', label: Text('Outgoing'), icon: Icon(Icons.call_made_rounded, size: 16)),
                ButtonSegment(value: 'incoming', label: Text('Incoming'), icon: Icon(Icons.call_received_rounded, size: 16)),
                ButtonSegment(value: 'missed', label: Text('Missed'), icon: Icon(Icons.call_missed_rounded, size: 16)),
              ],
              selected: {_direction},
              onSelectionChanged: (v) => setState(() => _direction = v.first),
            ),
            const SizedBox(height: 14),
            const Text('Outcome', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 4, children: [
              for (final o in _outcomes)
                ChoiceChip(label: Text(o.replaceAll('_', ' ')), selected: _outcome == o, onSelected: (on) => setState(() => _outcome = on ? o : null), visualDensity: VisualDensity.compact),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              SizedBox(
                width: 110,
                child: TextField(controller: _minutes, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Minutes', isDense: true)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.event_rounded, size: 18),
                  label: Text(_next == null ? 'Next follow-up (optional)' : _next.toString().substring(0, 16), overflow: TextOverflow.ellipsis),
                  onPressed: _pickNext,
                ),
              ),
            ]),
            const SizedBox(height: 12),
            TextField(controller: _notes, maxLines: 3, decoration: const InputDecoration(labelText: 'Notes (optional)', isDense: true, border: OutlineInputBorder())),
          ],
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_error!, style: const TextStyle(color: Color(0xFFDC2626)))),
          if (_lead != null) ...[
            const SizedBox(height: 14),
            SizedBox(width: double.infinity, child: FilledButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Saving…' : 'Save call log'))),
          ],
        ]),
      ),
    );
  }
}
