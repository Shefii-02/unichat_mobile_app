import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unichat_mobile_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:unichat_mobile_app/features/workspace/workspace_provider.dart';
import 'package:go_router/go_router.dart';
import 'package:unichat_mobile_app/core/theme/mockup_palette.dart';
import 'package:unichat_mobile_app/core/widgets/app_empty_state.dart';
import 'package:unichat_mobile_app/core/permissions/permission_guard.dart';
import 'package:unichat_mobile_app/features/leads/lead_stage.dart';
import 'package:unichat_mobile_app/features/leads/presentation/widgets/lead_contact_fields.dart';
import 'package:unichat_mobile_app/features/leads/presentation/widgets/lead_form_fields.dart';
import 'package:unichat_mobile_app/features/modules/_shared.dart';
import 'package:unichat_mobile_app/features/workspace_home/sales_feed.dart';
import 'package:unichat_mobile_app/core/api/leads_api.dart';
import 'package:unichat_mobile_app/core/api/leads_api.dart';
import 'package:unichat_mobile_app/core/api/staff_api.dart';

/// Lead pipeline list: All/New/Contacted/Won (Lead.stage) with search-by-name/phone, quick
/// call/message actions, and a FAB to add a lead. Backed by `GET /leads`
/// (LeadController::index — stage/search/per_page params; auto-scoped to the caller's own
/// leads unless they hold `leads.view_all`).
class LeadsPage extends StatefulWidget {
  const LeadsPage({super.key, this.source, this.title, this.initialStage, this.initialCard});

  /// Opens with this summary card lit (e.g. `fu_today` = today's follow-ups) — the Home cards use it.
  final String? initialCard;

  /// Opens already filtered to this stage (new | contacted | follow_up | enrolled | lost) — the Home cards use it.
  final String? initialStage;

  /// Only leads from this source (Lead sources → tap a source)
  final String? source;
  final String? title;
  @override
  State<LeadsPage> createState() => _LeadsPageState();
}

/// The Missed tab's key in [_stageFilters]. Never sent as a stage: it selects the `fu_missed_pending` card filter instead.
const _missedTab = '__missed';
const _missedCard = 'fu_missed_pending';

const _stageFilters = <(String label, String? stage)>[
  ('All', null),
  ('New', 'new'),
  ('Contacted', 'contacted'),
  ('Follow-up', 'follow_up'),
  ('Missed', _missedTab),   // not a stage: missed follow-ups (followup=missed_pending), kept in this strip so it opens like the others
  ('Won', 'enrolled'),
  ('Lost', 'lost'),
];

class _LeadsPageState extends State<LeadsPage> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  List<dynamic> _leads = [];
  bool _loading = true;
  String? _stage;
  int _seq = 0;               // numbers each request, so a slow older answer never overwrites a newer one
  String? _error;             // why the last load failed (shown with a Retry button instead of a silent empty list)
  bool? _tabActive;           // whether this tab is the one on screen (the bottom-nav tabs stay alive underneath)
  bool _mineOnly = false;   // Company Admin etc.: only the leads assigned to me (the Sales workspace is always this)
  bool _onlyStarred = false;   // show only the leads I starred
  String? _priority;           // filter drawer: priority key
  String? _source;             // filter drawer: lead source key
  bool? _contacted;            // filter drawer: true = already contacted, false = not yet
  String _created = '';        // filter drawer: '' | today | 7d | 30d
  bool _openOnly = false;      // filter drawer: leads still being worked (not won / lost)
  List<Map<String, dynamic>> _priorityOpts = [];
  List<Map<String, String>> _sourceOpts = [];
  int _page = 1;
  bool _hasMore = true;
  final _searchCtrl = TextEditingController();
  ProviderSubscription<String?>? _wsSub;
  Map<String, dynamic> _an = const {}; // GET /leads/analytics — the numbers on the summary cards
  String _card = ''; // the summary card (or sub-card) tapped: '' = none. Same keys as the web Leads page.

  @override
  void initState() {
    super.initState();
    _stage = widget.initialStage;
    _card = widget.initialCard ?? '';
    _load(reset: true);
    _loadCounts();
    _loadFilterOptions();
    // the tab stays alive when the workspace is switched on Home, so reload with the new scope
    _wsSub = ProviderScope.containerOf(context, listen: false).listen<String?>(
      activeWorkspaceProvider,
      (_, __) {
        _load(reset: true);
        _loadCounts();
      },
    );
  }

  /// The id whose leads are listed — the signed-in person in the Sales workspace / "My leads", otherwise everyone's.
  int? _ownerId() {
    final box = ProviderScope.containerOf(context, listen: false);
    return (box.read(activeWorkspaceProvider) == 'sales' || _mineOnly) ? box.read(authProvider).value?.id : null;
  }

  /// Priorities and lead sources for the filter drawer. Best effort — the sections just stay empty if these fail.
  Future<void> _loadFilterOptions() async {
    try {
      final p = await LeadsApi.priorities();
      final rows = (p['data'] as List?)?.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() ?? [];
      if (mounted) setState(() => _priorityOpts = rows);
    } catch (_) {}
    try {
      final r = await LeadsApi.sources();
      final m = r['sources'];
      if (m is Map && mounted) {
        setState(() => _sourceOpts = [for (final e in m.entries) {'key': '${e.key}', 'label': '${(e.value is Map ? (e.value as Map)['label'] : null) ?? e.key}'}]);
      }
    } catch (_) {}
  }

  /// created_from / created_to for the drawer's "Created" choice.
  Map<String, dynamic> _createdRange() {
    String ymd(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    final now = DateTime.now();
    return switch (_created) {
      'today' => {'created_from': ymd(now), 'created_to': ymd(now)},
      '7d' => {'created_from': ymd(now.subtract(const Duration(days: 6))), 'created_to': ymd(now)},
      '30d' => {'created_from': ymd(now.subtract(const Duration(days: 29))), 'created_to': ymd(now)},
      _ => const {},
    };
  }

  /// Numbers for the summary cards (GET /leads/analytics) — the same call the web page uses, so a card's number is exactly what its tap lists.
  /// Best effort: the cards show "—" if it fails.
  Future<void> _loadCounts() async {
    try {
      final myId = _ownerId();
      final res = await LeadsApi.analytics(staffId: myId);
      final a = res['analytics'];
      if (mounted && a is Map) setState(() => _an = Map<String, dynamic>.from(a));
    } catch (_) {}
  }

  /// What a tapped card asks the server for. Mirrors LeadsPage.tsx's `viewFilters` so web and mobile list the same leads.
  Map<String, dynamic> _cardFilters() {
    final d = DateTime.now();
    final today = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    final t = {'created_from': today, 'created_to': today};
    switch (_card) {
      case 'unassigned': return {'unassigned': 1};
      case 'assigned': return {'assigned': 1};
      case 'new': return t;
      case 'new_assigned': return {...t, 'assigned': 1};
      case 'new_unassigned': return {...t, 'unassigned': 1};
      case 'contacts': return t;
      case 'contacts_pending': return {...t, 'contacted': 0};
      case 'contacts_done': return {...t, 'contacted': 1};
      case 'called_today': return {'contact_from': today, 'contact_to': today};   // leads this person logged a call / note on today
      case 'transferred': return {'transferred': 1};   // leads that reached the owner from someone else
      case 'fu_due': return {'due_to': today};   // every open follow-up due today or earlier (today + missed) — what the Home card counts
      case 'fu_today': return {'followup': 'today_all'};
      case 'fu_today_pending': return {'followup': 'today_pending'};
      case 'fu_today_done': return {'followup': 'today_done'};
      case 'fu_missed': return {'followup': 'missed_all'};
      case 'fu_missed_pending': return {'followup': 'missed_pending'};
      case 'fu_missed_done': return {'followup': 'missed_done'};
      default: return const {};
    }
  }

  // The Leads tab lives on in the bottom bar after it was built. When it comes back on screen (e.g. tapping "My leads" on Home), reload so
  // it never shows a list that was empty or stale from before.
  // The Leads tab stays alive between visits, so a Home card that deep-links here (`/leads?stage=new`, `/leads?card=fu_today`) arrives as new
  // widget arguments — apply them and reload.
  @override
  void didUpdateWidget(covariant LeadsPage old) {
    super.didUpdateWidget(old);
    if (old.initialStage != widget.initialStage || old.initialCard != widget.initialCard) {
      setState(() {
        _stage = widget.initialStage;
        _card = widget.initialCard ?? '';
      });
      _load(reset: true);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final active = TickerMode.valuesOf(context).enabled;
    if (_tabActive == false && active) {
      _load(reset: true);
      _loadCounts();
    }
    _tabActive = active;
  }

  @override
  void dispose() {
    _wsSub?.close();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load({bool reset = false}) async {
    if (reset) {
      _page = 1;
      _leads = [];
    }
    final mine = ++_seq;
    setState(() { _loading = true; _error = null; });
    try {
      // In the Sales workspace the list is only the leads assigned to this person
      // listen: false — the very first load runs inside initState, where subscribing to an inherited widget is not allowed (it threw, so the
      // first load always ended in "Something went wrong" and only Retry, after the page was built, worked)
      final myId = _ownerId();
      final params = {
        'page': _page,
        if (myId != null) 'assigned_to': myId,
        if (widget.source != null) 'source': widget.source else if (_source != null) 'source': _source,
        if (_priority != null) 'priority': _priority,
        if (_contacted != null) 'contacted': _contacted! ? 1 : 0,
        if (_openOnly && _stage == null) 'open': 1,
        ..._createdRange(),
        if (_stage != null) 'stage': _stage,
        if (_onlyStarred) 'starred': 1,
        if (_searchCtrl.text.trim().isNotEmpty)
          'search': _searchCtrl.text.trim(),
        ..._cardFilters(),   // a card narrows the list further
      };
      final data = await LeadsApi.list(params);
      // debug log: the request + response of the leads list, to compare its total with the Home card numbers
      if (kDebugMode) debugPrint('[leads] GET /leads $params -> ${const JsonEncoder.withIndent('  ').convert(data)}', wrapWidth: 1024);
      if (!mounted || mine != _seq) return;   // a newer request has started — this answer is out of date
      final items = (data['data'] as List?) ?? [];
      setState(() {
        _leads = reset ? items : [..._leads, ...items];
        _hasMore = items.isNotEmpty;
        _loading = false;
      });
    } catch (e) {
      if (mounted && mine == _seq) setState(() { _loading = false; _error = apiErrorMessage(e); });
    }
  }

  Future<void> _createLead() async {
    if (await showNewLeadSheet(context)) _load(reset: true);
  }

  @override
  Widget build(BuildContext context) {
    // The bottom-nav tab bypasses the module catalogue's own permission gating entirely (it's
    // hardcoded in MainShell, not driven by AppModules) — self-check here so a role without
    // leads access can't reach it just by tapping the tab.
    if (!PermissionGuard.can('leads.view')) {
      return Scaffold(
        appBar: AppBar(title: const Text('Leads')),
        body: Center(
          child: Text(
            "You don't have access to this section",
            style: TextStyle(color: context.mutedColor),
          ),
        ),
      );
    }

    return Scaffold(
      key: _scaffoldKey,
      endDrawer: _filterDrawer(),
      onEndDrawerChanged: (open) { if (open) setState(() {}); },   // rebuild so the drawer starts from the filters that are really on
      floatingActionButton: FloatingActionButton(heroTag: null, 
        backgroundColor: M.lavenderMuted,
        onPressed: _createLead,
        child: const Icon(Icons.add_rounded),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              color: M.heroBg,
              padding: const EdgeInsets.fromLTRB(20, 10, 18, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    InkResponse(
                      onTap: () => context.canPop() ? context.pop() : context.go('/home'),
                      radius: 20,
                      child: const Padding(
                        padding: EdgeInsets.only(right: 10),
                        child: Icon(Icons.arrow_back_rounded, color: Colors.white, size: 22),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        widget.title ?? (_mineOnly || ProviderScope.containerOf(context, listen: false).read(activeWorkspaceProvider) == 'sales' ? 'My leads' : 'All leads'),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.search_rounded,
                          size: 18,
                          color: M.heroMuted,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _searchCtrl,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                            ),
                            decoration: const InputDecoration(
                              hintText: 'Search leads by name or phone',
                              hintStyle: TextStyle(
                                color: M.heroMuted,
                                fontSize: 13,
                              ),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(
                                vertical: 10,
                              ),
                            ),
                            textInputAction: TextInputAction.search,
                            onSubmitted: (_) => _load(reset: true),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            _statusTiles(),
            _filterBar(),
            Expanded(
              child:
                  _loading && _leads.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : _leads.isEmpty
                      // empty / error states scroll too, so pull-down refresh still works from them
                      ? RefreshIndicator(
                        onRefresh: () async {
                          await _load(reset: true);
                          unawaited(_loadCounts());
                        },
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
                          children: [
                            if (_error != null) ...[
                              Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: context.mutedColor)),
                              const SizedBox(height: 8),
                              Center(child: TextButton(onPressed: () => _load(reset: true), child: const Text('Retry'))),
                            ] else ...[
                              AppEmptyState(icon: Icons.people_outline, title: 'No leads', subtitle: 'No leads found for this filter.'),
                              if (_anyFilter)
                                Center(
                                  child: TextButton.icon(
                                    onPressed: _clearFilters,
                                    icon: const Icon(Icons.filter_alt_off_rounded, size: 18),
                                    label: const Text('Clear filters'),
                                  ),
                                ),
                            ],
                          ],
                        ),
                      )
                      : RefreshIndicator(
                        onRefresh: () async {
                          await _load(reset: true);
                          unawaited(_loadCounts());
                        },
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: _leads.length + (_hasMore ? 1 : 0),
                          itemBuilder: (_, i) {
                            if (i == _leads.length) {
                              return Center(
                                child: TextButton(
                                  onPressed: () {
                                    _page++;
                                    _load();
                                  },
                                  child: const Text('Load more'),
                                ),
                              );
                            }
                            return _leadRow(_leads[i]);
                          },
                        ),
                      ),
            ),
          ],
        ),
      ),
    );
  }

  /// Summary cards — each has a headline number and the two parts it splits into. Tap any number to list exactly those leads (same cards as the web Leads page).
  Widget _statusTiles() {
    final a = _an;
    Map<String, dynamic> m(String k) => (a[k] is Map) ? Map<String, dynamic>.from(a[k] as Map) : const {};
    int? n(Object? v) => a.isEmpty ? null : ((v as num?)?.toInt() ?? 0);
    final tot = n(a['total']);
    final un = n(a['unassigned']);
    final nt = m('new_today'), ct = m('contacts_today'), ft = m('followups_today'), fm = m('followups_missed');
    // (title, head key, head value, [(key, label, value, tint)])
    final cards = <(String, String, int?, List<(String, String, int?, Tint)>)>[
      if (!_mineOnly && ProviderScope.containerOf(context, listen: false).read(activeWorkspaceProvider) != 'sales')
        ('All leads', 'all', tot, [
          ('unassigned', 'Unassigned', un, tintAmber),
          ('assigned', 'Assigned', n(a['assigned']) ?? (tot == null || un == null ? null : (tot - un).clamp(0, tot)), tintPeach),
        ]),
      ('New today', 'new', n(nt['total']), [
        ('new_assigned', 'Assigned', n(nt['assigned']), tintPeach),
        ('new_unassigned', 'Unassigned', n(nt['unassigned']), tintAmber),
      ]),
      ("Today's contacts", 'contacts', n(ct['total']), [
        ('contacts_pending', 'Pending', n(ct['pending']), tintAmber),
        ('contacts_done', 'Completed', n(ct['completed']), tintGreen),
      ]),
      ("Today's follow-ups", 'fu_today', n(ft['total']), [
        ('fu_today_pending', 'Pending', n(ft['pending']), tintAmber),
        ('fu_today_done', 'Completed', n(ft['completed']), tintGreen),
      ]),
      ('Missed follow-ups', 'fu_missed', n(fm['total']), [
        ('fu_missed_pending', 'Pending', n(fm['pending']), tintRed),
        ('fu_missed_done', 'Completed late', n(fm['completed']), tintGreen),
      ]),
    ];
    // one card at a time; tapping the lit one again, or "All leads", clears it — and it replaces the stage pick
    void pick(String k) {
      setState(() {
        _card = (k == 'all' || _card == k) ? '' : k;
        _stage = null;
      });
      _load(reset: true);
    }

    Widget part(String key, String label, int? v, Tint t) => Expanded(
      child: GestureDetector(
        onTap: () => pick(key),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
          decoration: BoxDecoration(
            color: t.$1,
            borderRadius: BorderRadius.circular(8),
            border: _card == key ? Border.all(color: t.$2, width: 1.5) : null,
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 9.5, color: t.$3)),
            Text(v == null ? '—' : '$v', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: t.$2)),
          ]),
        ),
      ),
    );

    return SizedBox(
      height: 112,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        scrollDirection: Axis.horizontal,
        itemCount: cards.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final c = cards[i];
          final lit = c.$2 == 'all' ? _card == '' : (_card == c.$2 || c.$4.any((p) => p.$1 == _card));
          return Container(
            width: 190,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: lit ? M.lavenderMuted : context.lineColor, width: lit ? 1.6 : 1),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => pick(c.$2),
                child: Row(children: [
                  Expanded(child: Text(c.$1, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5, color: context.mutedColor))),
                  Text(c.$3 == null ? '—' : '${c.$3}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                ]),
              ),
              const SizedBox(height: 6),
              Row(children: [part(c.$4[0].$1, c.$4[0].$2, c.$4[0].$3, c.$4[0].$4), const SizedBox(width: 6), part(c.$4[1].$1, c.$4[1].$2, c.$4[1].$3, c.$4[1].$4)]),
            ]),
          );
        },
      ),
    );
  }

  bool get _anyFilter => _stage != null || _card.isNotEmpty || _onlyStarred || _priority != null || _source != null || _contacted != null || _created.isNotEmpty || _openOnly || _searchCtrl.text.trim().isNotEmpty;

  void _clearFilters() {
    setState(() {
      _stage = null;
      _card = '';
      _onlyStarred = false;
      _priority = null;
      _source = null;
      _contacted = null;
      _created = '';
      _openOnly = false;
      _searchCtrl.clear();
    });
    _load(reset: true);
  }

  bool get _inSales => ProviderScope.containerOf(context, listen: false).read(activeWorkspaceProvider) == 'sales';

  /// " 12" after a tab's name: leads in that stage (All = every lead in scope) — from GET /leads/analytics, the same call as the summary cards.
  String _tabCount(String? stage) {
    if (_an.isEmpty) return '';
    if (stage == _missedTab) {
      final fm = _an['followups_missed'];
      final pending = fm is Map ? (fm['pending'] as num?)?.toInt() : null;
      return pending == null ? '' : ' $pending';
    }
    final v = stage == null ? _an['total'] : (_an['by_stage'] is Map ? (_an['by_stage'] as Map)[stage] : null);
    final n = (v as num?)?.toInt() ?? (stage == null ? null : 0);
    return n == null ? '' : ' $n';
  }

  /// Is this tab the lit one? Missed is lit by its card; every other tab by its stage (and then no Missed card is active).
  bool lit(String? tab) => tab == _missedTab ? _card == _missedCard : (_stage == tab && _card != _missedCard);

  /// Stage tabs (All · New · Contacted · Follow-up · Missed · Won · Lost) with the filter button inline at the end — it opens the drawer for the rest.
  Widget _filterBar() {
    final extra = (_onlyStarred ? 1 : 0) + (_mineOnly && !_inSales ? 1 : 0) + (_priority != null ? 1 : 0) + (_source != null ? 1 : 0) + (_contacted != null ? 1 : 0) + (_created.isNotEmpty ? 1 : 0) + (_openOnly ? 1 : 0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 4),
      child: Row(children: [
        Expanded(
          child: Container(
            height: 40,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(color: const Color(0xFFE9EAF0), borderRadius: BorderRadius.circular(10)),
            child: ListView(scrollDirection: Axis.horizontal, children: [
              for (final f in _stageFilters)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    setState(() {
                      if (f.$2 == _missedTab) { _stage = null; _card = _missedCard; }   // list: GET /leads?assigned_to=me&followup=missed_pending
                      else { _stage = f.$2; _card = ''; }
                    });
                    _load(reset: true);
                  },
                  child: Container(
                    height: 34,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: lit(f.$2) ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(8)),
                    child: Text('${f.$1}${_tabCount(f.$2)}', style: TextStyle(fontSize: 12.5, fontWeight: lit(f.$2) ? FontWeight.w600 : FontWeight.w400, color: lit(f.$2) ? const Color(0xFF16151F) : const Color(0xFF5B5A6B))),
                  ),
                ),
            ]),
          ),
        ),
        IconButton(
          tooltip: 'Filter',
          onPressed: () => _scaffoldKey.currentState?.openEndDrawer(),
          icon: Badge(isLabelVisible: extra > 0, label: Text('$extra'), child: const Icon(Icons.tune_rounded)),
        ),
      ]),
    );
  }

  /// Side drawer with every filter; nothing changes until Apply.
  Widget _filterDrawer() {
    var dStarred = _onlyStarred;
    var dMine = _mineOnly;
    var dPriority = _priority;
    var dSource = _source;
    var dContacted = _contacted;
    var dCreated = _created;
    var dOpen = _openOnly;
    Widget title(String t) => Padding(padding: const EdgeInsets.only(top: 16, bottom: 8), child: Text(t, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)));
    return Drawer(
      width: 320,
      child: SafeArea(
        child: StatefulBuilder(
          builder: (ctx, set) {
            Widget choice<T>(String label, T value, T? current, void Function(T?) pick, {Color? color}) => ChoiceChip(
                  label: Text(label),
                  avatar: color == null ? null : CircleAvatar(radius: 5, backgroundColor: color),
                  selected: current == value,
                  showCheckmark: false,
                  onSelected: (on) => set(() => pick(on ? value : null)),
                );
            Color? hex(Object? c) {
              final t = '${c ?? ''}'.replaceAll('#', '');
              final v = int.tryParse(t.length == 6 ? 'FF$t' : t, radix: 16);
              return v == null ? null : Color(v);
            }
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 8, 4),
                child: Row(children: [
                  const Expanded(child: Text('Filter leads', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
                  IconButton(tooltip: 'Close', icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(ctx)),
                ]),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), children: [
                  if (_priorityOpts.isNotEmpty) ...[
                    title('Priority'),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      for (final p in _priorityOpts) choice<String>('${p['label'] ?? p['key']}', '${p['key']}', dPriority, (v) => dPriority = v, color: hex(p['color'])),
                    ]),
                  ],
                  if (_sourceOpts.isNotEmpty && widget.source == null) ...[
                    title('Lead source'),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      for (final o in _sourceOpts) choice<String>(o['label']!, o['key']!, dSource, (v) => dSource = v),
                    ]),
                  ],
                  title('Contacted'),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    choice<bool>('Contacted', true, dContacted, (v) => dContacted = v),
                    choice<bool>('Not contacted yet', false, dContacted, (v) => dContacted = v),
                  ]),
                  title('Created'),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final c in const [('today', 'Today'), ('7d', 'Last 7 days'), ('30d', 'Last 30 days')]) choice<String>(c.$2, c.$1, dCreated.isEmpty ? null : dCreated, (v) => dCreated = v ?? ''),
                  ]),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Open leads only'),
                    subtitle: const Text('Hide won and lost'),
                    value: dOpen,
                    onChanged: (v) => set(() => dOpen = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('My leads only'),
                    subtitle: Text(_inSales ? 'Always on in the Sales workspace' : 'Leads assigned to me'),
                    value: dMine || _inSales,
                    onChanged: _inSales ? null : (v) => set(() => dMine = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Starred only'),
                    secondary: Icon(dStarred ? Icons.star_rounded : Icons.star_outline_rounded, color: dStarred ? const Color(0xFFF59E0B) : null),
                    value: dStarred,
                    onChanged: (v) => set(() => dStarred = v),
                  ),
                ]),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => set(() {
                        dStarred = false;
                        dMine = false;
                        dPriority = null;
                        dSource = null;
                        dContacted = null;
                        dCreated = '';
                        dOpen = false;
                      }),
                      child: const Text('Reset'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        final mineChanged = dMine != _mineOnly;
                        setState(() {
                          _onlyStarred = dStarred;
                          _mineOnly = dMine;
                          _priority = dPriority;
                          _source = dSource;
                          _contacted = dContacted;
                          _created = dCreated;
                          _openOnly = dOpen;
                          _card = '';
                        });
                        _load(reset: true);
                        if (mineChanged) _loadCounts();
                      },
                      child: const Text('Apply'),
                    ),
                  ),
                ]),
              ),
            ]);
          },
        ),
      ),
    );
  }

  /// One lead as the same card the Sales home's Hot leads tab uses: priority + source chips, round call / WhatsApp buttons,
  /// swipe right = call, swipe left = WhatsApp, tap = lead details page, long-press = details sheet.
  Widget _leadRow(Map<String, dynamic> lead) {
    final contact = (lead['contact'] as Map?)?.cast<String, dynamic>() ?? const <String, dynamic>{};
    final name = '${contact['name'] ?? ''}'.trim();
    final phone = '${contact['phone'] ?? ''}';
    final stage = lead['stage'] as String? ?? 'new';
    final product = '${(lead['listing'] as Map?)?['title'] ?? ''}'.trim();   // the product / service enquired about
    final item = <String, dynamic>{
      'id': lead['id'],
      'lead_id': lead['id'],
      'name': name.isEmpty ? (phone.isEmpty ? 'Unknown' : phone) : name,
      'phone': phone,
      'subtitle': product.isEmpty ? stageLabel(stage) : '${stageLabel(stage)} · 🎓 $product',
      'show_phone': true,
      'at': lead['last_activity_at'] ?? lead['updated_at'] ?? lead['created_at'],
      'overdue': false,
      'stage': stage,
      'priority': lead['priority'],
      'source': lead['source'],
      'origin': lead['origin_label'],
      'email': contact['email'],
    };
    return SalesFeed.row(key: ValueKey('lead-${lead['id']}'), rowItem: item, onChanged: () => _load(reset: true));
  }
}

/// "New lead" form as a tall sheet — used by the Leads tab and the Sales dashboard's quick action. True when a lead was created.
Future<bool> showNewLeadSheet(BuildContext context) async {
  // Full staff roster was fetched here regardless of staff.view — the "Assign to" field
  // below already tolerates an empty list, so gating the fetch just omits that field.
  List<Map<String, dynamic>> staff = const [];
  if (PermissionGuard.can('staff.view')) {
    try {
      staff = await StaffApi.list();
    } catch (_) {
      staff = const [];
    }
  }
  if (!context.mounted) return false;
  final myId = ProviderScope.containerOf(context, listen: false).read(authProvider).value?.id;   // read before any await below
  final data = <String, dynamic>{};
  final who = LeadContactState();
  final form = LeadFormState();
  bool addToMine = true;   // new leads go to "My leads" unless it is unticked (then an optional "Assign to" shows)
  int? openLeadId;   // set when the customer already has an open lead and the staff chose to go to it
  final ok = await showFormSheet(
    context,
    title: 'New lead',
    submitLabel: 'Create',
    fields:
        (ctx) => [
          LeadContactFields(state: who),
          LeadOriginField(
            state: form,
          ), // first: which number / account / campaign it came from
          LeadItemField(state: form),
          LeadCategoriesField(state: form),
          FRadio<String>(
            label: 'Priority',
            options: const ['low', 'medium', 'high'],
            initial: 'medium',
            onSaved: (v) => data['priority'] = v ?? 'medium',
          ),
          // "Add to my leads" is ticked by default; unticking it reveals an optional "Assign to" (ticked = mine, whatever was picked is ignored)
          StatefulBuilder(
            builder: (_, setS) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CheckboxListTile(
                  value: addToMine,
                  onChanged: (v) => setS(() => addToMine = v ?? true),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text('Add to my leads', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                  subtitle: Text(
                    addToMine
                        ? 'Assigned to you — it appears under My leads.'
                        : 'Not added to your leads. Pick who gets it below, or leave it empty and the assignment rules decide.',
                    style: const TextStyle(fontSize: 11.5),
                  ),
                ),
                if (!addToMine && staff.isNotEmpty)
                  FSelect<Map<String, dynamic>>(
                    label: 'Assign to (optional)',
                    options: staff,
                    labelOf: (s) => '${s['name']}',
                    onSaved: (s) => s?['id'] != null ? data['assigned_to'] = s!['id'] : null,
                  ),
              ],
            ),
          ),
          FText(
            label: 'Notes',
            maxLines: 3,
            onSaved: (v) => v.isEmpty ? null : data['notes'] = v,
          ),
        ],
    onSubmit: () async {
      if (!who.ready) throw Exception('Wait for the number check to finish.');
      data['contact_id'] = await who.save();
      data.addAll(form.originData());
      if (form.categories.isNotEmpty) data['categories'] = form.categories;
      if (form.itemId != null) data['listing_id'] = form.itemId;
      // "Add to my leads": ticked = assigned to me; unticked = the staff member picked, or nobody (the assignment rules decide)
      if (addToMine) {
        data.remove('assigned_to');   // ticked = mine, even if a staff member was picked before it was ticked again
        if (myId != null) data['assigned_to'] = myId;
      }
      try {
        await LeadsApi.create(data: data);
      } on DioException catch (e) {
        final body = e.response?.data;
        final existing = body is Map && body['error_code'] == 'duplicate_lead' ? body['existing_lead'] : null;
        if (existing is! Map || !context.mounted) rethrow;
        // the customer already has an open lead: tell who owns it, let staff note what the customer needs, and ask whether to open it
        final choice = await _askOpenExistingLead(context, Map<String, dynamic>.from(existing),
            customer: who.name.text.trim().isEmpty ? who.phone.text.trim() : who.name.text.trim(), defaultNote: '${data['notes'] ?? ''}');
        if (choice == null) rethrow;      // "No": stay on the form with the usual message
        openLeadId = choice;
      }
    },
  );
  if (ok && openLeadId != null && context.mounted) context.push('/lead-detail/$openLeadId');
  // The sheet is still sliding out (and its fields still reading these controllers) the moment the future completes —
  // disposing right now crashes the closing animation. Let it finish first.
  Future.delayed(const Duration(milliseconds: 500), () {
    who.dispose();
    form.dispose();
  });
  return ok;
}


/// "This customer already has an open lead": who owns it, a warning when it isn't the user's, a note box for what the customer needs now
/// (saved as an activity on that lead) and "Open that lead?". Returns the lead id when the user says Yes, null for No.
Future<int?> _askOpenExistingLead(BuildContext context, Map<String, dynamic> lead, {required String customer, String defaultNote = ''}) {
  final id = (lead['id'] as num).toInt();
  final owner = lead['assigned_to'] is Map ? '${(lead['assigned_to'] as Map)['name']}' : null;
  final mine = lead['mine'] == true, canView = lead['can_view'] != false, claimable = lead['claimable'] == true;
  final note = TextEditingController(text: defaultNote);
  bool saving = false, saved = false, taken = false, opening = false;   // taken: an unowned lead has been assigned to me
  return showDialog<int?>(
    context: context,
    builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
      // nobody owns it yet → assign it to me first (needed to open it or write on it), once
      Future<void> claimIfUnowned() async {
        if (claimable && !taken) {
          await LeadsApi.claim(id);
          taken = true;
        }
      }

      Future<void> openIt() async {
        setS(() => opening = true);
        try {
          await claimIfUnowned();
          if (ctx.mounted) Navigator.pop(ctx, id);
        } catch (e) {
          setS(() => opening = false);
          if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
        }
      }

      Future<void> saveNote() async {
        if (note.text.trim().isEmpty) return;
        setS(() => saving = true);
        try {
          await claimIfUnowned();
          await LeadsApi.addNote(id, data: {'content': 'New enquiry: ${note.text.trim()}'});
          setS(() { saved = true; saving = false; });
        } catch (e) {
          setS(() => saving = false);
          if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
        }
      }

      return AlertDialog(
        title: const Text('Already an open lead'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(customer.isEmpty ? 'This customer' : customer, style: const TextStyle(fontWeight: FontWeight.w700)),
            Text('Stage: ${'${lead['stage']}'.replaceAll('_', ' ')}${lead['item'] != null ? ' · Product / service: ${lead['item']}' : ''} · Assigned to: ${owner ?? 'nobody yet'}${mine ? ' (you)' : ''}', style: const TextStyle(fontSize: 12.5)),
            const SizedBox(height: 10),
            if (!canView)
              _dupNotice('This lead belongs to ${owner ?? 'another staff member'} and you can\'t open it. Ask them or a team head to add this enquiry.', const Color(0xFFDC2626))
            else if (claimable && !taken)
              _dupNotice('This lead has no owner yet. Opening it (or saving a note on it) assigns it to you.', const Color(0xFF2563EB))
            else if (!mine && !taken)
              _dupNotice('This lead is not assigned to you${owner != null ? ' — it belongs to $owner' : ' — it has no owner yet'}. You can still open it and add what the customer needs.', const Color(0xFFD97706)),
            if (canView) ...[
              const SizedBox(height: 10),
              const Text('What does the customer need now?', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              const SizedBox(height: 6),
              TextField(controller: note, maxLines: 3, onChanged: (_) => setS(() => saved = false), decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'Saved as an activity on that lead')),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(onPressed: saving || saved || note.text.trim().isEmpty ? null : saveNote, child: Text(saved ? '✓ Saved to that lead' : saving ? 'Saving…' : 'Save to that lead')),
              ),
            ],
            const SizedBox(height: 4),
            const Text('Open that lead?', style: TextStyle(fontWeight: FontWeight.w700)),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, null), child: const Text('No')),
          FilledButton(onPressed: canView && !opening ? openIt : null, child: Text(opening ? 'Opening…' : (claimable && !taken ? 'Yes, open & assign to me' : 'Yes, open lead'))),
        ],
      );
    }),
  ).whenComplete(() {
    // the dialog is still sliding out (its note field still reads this controller) — dispose after it has gone
    Future.delayed(const Duration(milliseconds: 500), note.dispose);
  });
}

Widget _dupNotice(String text, Color c) => Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10), border: Border.all(color: c.withValues(alpha: 0.35))),
      child: Text('⚠ $text', style: TextStyle(fontSize: 12.5, color: c)),
    );
