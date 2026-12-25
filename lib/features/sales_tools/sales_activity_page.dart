import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:unichat_mobile_app/core/constants/app_colors.dart';
import 'package:unichat_mobile_app/core/permissions/permission_guard.dart';
import 'package:unichat_mobile_app/features/modules/_shared.dart';

/// Sales activity: calls, follow-ups and conversions for a day and the month it falls in, against the targets.
///   Me   GET /hr/sales-activity/me?date=        my numbers, the day's activity timeline
///   Team GET /hr/sales-activity/team?date=      everyone (only for people with hr.sales_activity.view, or the owner); tap a person for their day
/// [staffId] opens one person's day directly (GET /hr/sales-activity/staff/{id}).
class SalesActivityPage extends StatefulWidget {
  const SalesActivityPage({super.key, this.staffId, this.team = false});
  final int? staffId;
  final bool team;
  @override
  State<SalesActivityPage> createState() => _SalesActivityPageState();
}

class _SalesActivityPageState extends State<SalesActivityPage> {
  DateTime _day = DateTime.now();
  bool _team = false;
  Map<String, dynamic>? _me;
  List<Map<String, dynamic>> _staff = [];
  Map<String, dynamic> _totals = {};
  bool _loading = true;
  String? _error;
  int _seq = 0;

  bool get _canTeam => widget.staffId == null && (PermissionGuard.can('hr.sales_activity.view') || PermissionGuard.isManager);
  String get _date => DateFormat('yyyy-MM-dd').format(_day);

  @override
  void initState() {
    super.initState();
    _team = widget.team && _canTeam;
    _load();
  }

  Map<String, dynamic> _m(Object? o) => o is Map ? o.cast<String, dynamic>() : <String, dynamic>{};
  List<Map<String, dynamic>> _l(Object? o) => o is List ? o.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : <Map<String, dynamic>>[];
  int _i(Object? v) => (v as num?)?.toInt() ?? 0;

  Future<void> _load() async {
    final mine = ++_seq;
    setState(() { _loading = true; _error = null; });
    try {
      if (_team) {
        final r = await Api.raw.get('/hr/sales-activity/team', queryParameters: {'date': _date});
        final b = _m(r.data);
        if (!mounted || mine != _seq) return;
        setState(() { _staff = _l(b['staff']); _totals = _m(b['totals']); });
      } else {
        final path = widget.staffId != null ? '/hr/sales-activity/staff/${widget.staffId}' : '/hr/sales-activity/me';
        final r = await Api.raw.get(path, queryParameters: {'date': _date});
        if (!mounted || mine != _seq) return;
        setState(() => _me = r.data is Map ? _m(r.data) : null);
      }
    } catch (e) {
      if (mounted && mine == _seq) setState(() => _error = apiErrorMessage(e));
    } finally {
      if (mounted && mine == _seq) setState(() => _loading = false);
    }
  }

  void _shift(int days) {
    final d = _day.add(Duration(days: days));
    if (d.isAfter(DateTime.now())) return;
    setState(() => _day = d);
    _load();
  }

  Future<void> _pick() async {
    final d = await showDatePicker(context: context, initialDate: _day, firstDate: DateTime(DateTime.now().year - 2), lastDate: DateTime.now());
    if (d != null) { setState(() => _day = d); _load(); }
  }

  // ── pieces ──
  Widget _stat(String label, Object? value, Color color, {String? sub}) => Expanded(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 3),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(12)),
          child: Column(children: [
            FittedBox(fit: BoxFit.scaleDown, child: Text('${value ?? 0}', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color))),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
            if (sub != null) Text(sub, style: TextStyle(fontSize: 10, color: color.withValues(alpha: 0.8))),
          ]),
        ),
      );

  /// A label with "done of target" and a bar; no bar when there is no target.
  Widget _bar(String label, int done, int? pct, int target, Color color) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600))),
            Text(target > 0 ? '$done / $target' : '$done', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
          ]),
          if (target > 0) Padding(padding: const EdgeInsets.only(top: 4), child: ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: ((pct ?? 0) / 100).clamp(0, 1).toDouble(), minHeight: 6, color: color, backgroundColor: color.withValues(alpha: 0.15)))),
        ]),
      );

  Widget _card(String title, List<Widget> children) => Container(
        margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(14), border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: 0.5))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          ...children,
        ]),
      );

  Widget _person(Map<String, dynamic> d) {
    final day = _m(d['day']), month = _m(d['month']), t = _m(d['targets']), pipe = _m(d['pipeline']);
    final timeline = _l(d['timeline']);
    return ListView(padding: const EdgeInsets.only(bottom: 28), children: [
      if (widget.staffId != null) Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 0), child: Text('${d['name'] ?? ''}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
      _card('Today · ${DateFormat('d MMM').format(_day)}', [
        Row(children: [
          _stat('Calls', day['calls'], AppColors.primary),
          _stat('Connected', day['connected'], const Color(0xFF15803D)),
          _stat('Talk min', day['talk_minutes'], const Color(0xFF2563EB)),
        ]),
        const SizedBox(height: 6),
        Row(children: [
          _stat('Assigned', day['assigned'], const Color(0xFF7C3AED)),
          _stat('Converted', day['converted'], const Color(0xFF15803D)),
          _stat('Lost', day['lost'], const Color(0xFFDC2626)),
          _stat('Follow-ups due', day['follow_ups_due'], const Color(0xFFB45309)),
        ]),
        const SizedBox(height: 8),
        _bar('New-lead calls', _i(day['new_calls']), day['new_calls_pct'] as int?, _i(t['daily_new_lead_calls']), AppColors.primary),
        _bar('Follow-up calls', _i(day['follow_up_calls']), day['follow_up_calls_pct'] as int?, _i(t['daily_follow_up_calls']), const Color(0xFF2563EB)),
      ]),
      _card('This month · ${DateFormat('MMMM').format(_day)}', [
        Row(children: [
          _stat('Calls', month['calls'], AppColors.primary),
          _stat('Converted', month['converted'], const Color(0xFF15803D)),
          _stat('Assigned', month['assigned'], const Color(0xFF7C3AED)),
        ]),
        const SizedBox(height: 8),
        _bar('Calls', _i(month['calls']), month['calls_pct'] as int?, _i(t['monthly_calls']), AppColors.primary),
        _bar('Conversions', _i(month['converted']), month['conversions_pct'] as int?, _i(t['monthly_conversions']), const Color(0xFF15803D)),
        if (month['cost_per_conversion'] != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('Cost per conversion ₹${NumberFormat.decimalPattern('en_IN').format((month['cost_per_conversion'] as num).round())}${month['cost_over_limit'] == true ? '  ·  over the limit' : ''}',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: month['cost_over_limit'] == true ? const Color(0xFFDC2626) : null)),
          ),
      ]),
      _card('My open leads', [
        Row(children: [_stat('New', pipe['new'], const Color(0xFF7C3AED)), _stat('Contacted', pipe['contacted'], const Color(0xFF2563EB)), _stat('Follow-up', pipe['follow_up'], const Color(0xFFB45309))]),
      ]),
      _card('Activity on ${DateFormat('d MMM').format(_day)} · ${timeline.length}', [
        if (timeline.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Text('Nothing logged that day.')),
        for (final a in timeline)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            onTap: a['lead_id'] == null ? null : () => context.push('/lead-detail/${a['lead_id']}'),
            leading: Icon(a['kind'] == 'call' ? Icons.call_rounded : Icons.edit_note_rounded, size: 20, color: AppColors.primary),
            title: Text('${a['contact'] ?? 'Lead'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text([str(a['kind']), str(a['outcome']).replaceAll('_', ' '), if (a['first'] == true) 'first contact', if (_i(a['duration_seconds']) > 0) '${_i(a['duration_seconds']) ~/ 60}m'].where((e) => e.isNotEmpty).join(' · ')),
            trailing: Text(DateFormat('h:mm a').format(DateTime.tryParse('${a['at']}')?.toLocal() ?? DateTime.now()), style: const TextStyle(fontSize: 11)),
          ),
      ]),
    ]);
  }

  Widget _teamList() {
    final day = _m(_totals['day']), month = _m(_totals['month']);
    return ListView(padding: const EdgeInsets.only(bottom: 28), children: [
      _card('Team · ${DateFormat('d MMM').format(_day)}', [
        Row(children: [_stat('Calls', day['calls'], AppColors.primary), _stat('Converted', day['converted'], const Color(0xFF15803D)), _stat('Assigned', day['assigned'], const Color(0xFF7C3AED))]),
        const SizedBox(height: 6),
        Row(children: [_stat('Month calls', month['calls'], AppColors.primary), _stat('Month converted', month['converted'], const Color(0xFF15803D))]),
      ]),
      const Padding(padding: EdgeInsets.fromLTRB(16, 14, 16, 4), child: Text('People', style: TextStyle(fontWeight: FontWeight.w800))),
      for (final s in _staff)
        ListTile(
          onTap: () => context.push('/sales-activity?staff=${s['id']}'),
          title: Text('${s['name']}', style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text('${_i(_m(s['day'])['calls'])} calls today · ${_i(_m(s['day'])['converted'])} converted · ${_i(_m(s['month'])['calls'])} calls this month'),
          trailing: const Icon(Icons.chevron_right_rounded),
        ),
      if (_staff.isEmpty && !_loading) const Padding(padding: EdgeInsets.all(32), child: Center(child: Text('No sales staff yet.'))),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sales activity'), bottom: PreferredSize(
        preferredSize: Size.fromHeight(_canTeam ? 96 : 52),
        child: Column(children: [
          if (_canTeam)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: SegmentedButton<bool>(
                segments: const [ButtonSegment(value: false, label: Text('Me')), ButtonSegment(value: true, label: Text('Team'))],
                selected: {_team},
                onSelectionChanged: (v) { setState(() => _team = v.first); _load(); },
              ),
            ),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(onPressed: () => _shift(-1), icon: const Icon(Icons.chevron_left_rounded)),
            TextButton.icon(onPressed: _pick, icon: const Icon(Icons.event_rounded, size: 18), label: Text(DateFormat('EEE, d MMM yyyy').format(_day))),
            IconButton(onPressed: DateUtils.isSameDay(_day, DateTime.now()) ? null : () => _shift(1), icon: const Icon(Icons.chevron_right_rounded)),
          ]),
        ]),
      )),
      body: _error != null
          ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text(_error!), TextButton(onPressed: _load, child: const Text('Retry'))]))
          : _loading && (_team ? _staff.isEmpty : _me == null)
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _load,
                  child: _team
                      ? _teamList()
                      : _me == null
                          ? ListView(children: const [SizedBox(height: 120), Center(child: Text('No sales activity for you yet.\nIt shows once you work leads.', textAlign: TextAlign.center))])
                          : _person(_me!),
                ),
    );
  }
}
