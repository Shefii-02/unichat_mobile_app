import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unichat_mobile_app/core/constants/app_colors.dart';
import 'package:unichat_mobile_app/core/network/api.dart';
import 'package:unichat_mobile_app/core/widgets/app_empty_state.dart';
import 'package:unichat_mobile_app/features/modules/_shared.dart';

/// The sales-staff day tools, matching the web app: My Day, My Earnings, the end-of-day report, field visits (GPS check-in) and quick WhatsApp messages.

void _toast(BuildContext c, String m) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));
Map<String, dynamic> _m(Object? o) => o is Map ? o.cast<String, dynamic>() : <String, dynamic>{};
List<Map<String, dynamic>> _l(Object? o) => o is List ? o.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : <Map<String, dynamic>>[];
String _inr(Object? v) => '₹${NumberFormat.decimalPattern('en_IN').format(((v as num?) ?? 0).round())}';
String _day(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

/// A page that loads one JSON map and shows [build] with a pull-to-refresh.
class _Loader extends StatefulWidget {
  const _Loader({required this.title, required this.path, required this.build, this.query});
  final String title, path;
  final Map<String, dynamic>? query;
  final Widget Function(BuildContext, Map<String, dynamic>, Future<void> Function() reload) build;
  @override
  State<_Loader> createState() => _LoaderState();
}

class _LoaderState extends State<_Loader> {
  Map<String, dynamic>? _d;
  String? _err;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    try {
      final r = await Api.raw.get(widget.path, queryParameters: widget.query);
      if (mounted) setState(() { _d = _m(r.data); _err = null; });
    } catch (e) { if (mounted) setState(() => _err = apiErrorMessage(e)); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: _d == null
            ? Center(child: _err != null ? Padding(padding: const EdgeInsets.all(24), child: Text(_err!, textAlign: TextAlign.center)) : const CircularProgressIndicator())
            : RefreshIndicator(onRefresh: _load, child: widget.build(context, _d!, _load)),
      );
}

// ── My Day ──────────────────────────────────────────────────────────────────────────────────────────────────────────────
class MyDayPage extends StatelessWidget {
  const MyDayPage({super.key});
  @override
  Widget build(BuildContext context) => _Loader(
        title: 'My Day',
        path: '/hr/my-day',
        build: (ctx, d, reload) {
          final sections = [('Overdue', _l(d['overdue']), const Color(0xFFDC2626)), ('Today', _l(d['today']), AppColors.primary), ('Tomorrow', _l(d['tomorrow']), AppColors.textSecondary)];
          if (sections.every((s) => s.$2.isEmpty)) return ListView(children: const [SizedBox(height: 120), AppEmptyState(icon: Icons.task_alt_rounded, title: 'Nothing waiting', subtitle: 'A good time to work your pending leads.')]);
          Future<void> act(Map<String, dynamic> x, String what) async {
            try {
              if (what == 'done') {
                await Api.raw.post('/tasks/${x['task_id']}/toggle');
              } else {
                final t = what == '1h' ? DateTime.now().add(const Duration(hours: 1)) : DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day + 1, 10);
                await Api.raw.patch('/tasks/${x['task_id']}', data: {'due_at': DateFormat('yyyy-MM-dd HH:mm:ss').format(t)});
              }
              await reload();
            } catch (e) { if (ctx.mounted) _toast(ctx, apiErrorMessage(e)); }
          }
          return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
            for (final s in sections)
              if (s.$2.isNotEmpty) ...[
                Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 6), child: Text('${s.$1} · ${s.$2.length}', style: TextStyle(fontWeight: FontWeight.w700, color: s.$3))),
                for (final x in s.$2)
                  ListTile(
                    onTap: x['lead_id'] != null ? () => ctx.push('/lead-detail/${x['lead_id']}') : null,
                    leading: Icon(x['kind'] == 'followup' ? Icons.phone_callback_rounded : x['kind'] == 'event' ? Icons.event_rounded : Icons.check_circle_outline_rounded, color: s.$3),
                    title: Text('${x['title'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text([DateFormat('h:mm a').format(DateTime.tryParse('${x['at']}')?.toLocal() ?? DateTime.now()), if ((x['sub'] ?? '') != '') '${x['sub']}'].join(' · '), style: const TextStyle(fontSize: 12)),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      if ('${x['phone'] ?? ''}'.isNotEmpty) IconButton(icon: const Icon(Icons.call_rounded, color: Color(0xFF16A34A)), onPressed: () => launchUrl(Uri.parse('tel:${x['phone']}'))),
                      if (x['task_id'] != null)
                        PopupMenuButton<String>(
                          onSelected: (v) => act(x, v),
                          itemBuilder: (_) => const [PopupMenuItem(value: 'done', child: Text('✔ Done')), PopupMenuItem(value: '1h', child: Text('⏰ +1 hour')), PopupMenuItem(value: 'tom', child: Text('🌙 Tomorrow 10:00'))],
                        ),
                    ]),
                  ),
              ],
          ]);
        },
      );
}

// ── My Earnings ─────────────────────────────────────────────────────────────────────────────────────────────────────────
class MyEarningsPage extends StatelessWidget {
  const MyEarningsPage({super.key});
  @override
  Widget build(BuildContext context) => _Loader(
        title: 'My Earnings',
        path: '/hr/earnings/me',
        build: (ctx, d, _) {
          final t = _m(d['totals']);
          final rows = _l(d['rows']);
          Widget tile(String l, Object? v, Color c) => Expanded(child: Container(margin: const EdgeInsets.all(4), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: c.withValues(alpha: .12), borderRadius: BorderRadius.circular(12)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(l, style: TextStyle(fontSize: 11, color: c)), const SizedBox(height: 4), Text(_inr(v), style: TextStyle(fontWeight: FontWeight.w700, color: c))])));
          return ListView(padding: const EdgeInsets.all(12), children: [
            Row(children: [tile('Pending', t['pending'], const Color(0xFFD97706)), tile('Approved', t['approved'], const Color(0xFF2563EB)), tile('Paid', t['paid'], const Color(0xFF16A34A))]),
            const SizedBox(height: 8),
            if (rows.isEmpty) const Padding(padding: EdgeInsets.all(40), child: Center(child: Text('Nothing earned in this period yet.'))),
            for (final x in rows)
              Card(child: ListTile(
                title: Text('${x['title'] ?? ''}', maxLines: 2),
                subtitle: Text('${DateFormat('d MMM').format(DateTime.tryParse('${x['earned_on']}') ?? DateTime.now())} · ${x['rule'] ?? '—'} · ${x['status']}', style: const TextStyle(fontSize: 12)),
                trailing: Text(_inr(x['amount']), style: const TextStyle(fontWeight: FontWeight.w700)),
              )),
          ]);
        },
      );
}

// ── End-of-day report ───────────────────────────────────────────────────────────────────────────────────────────────────
class DayReportPage extends StatefulWidget {
  const DayReportPage({super.key});
  @override
  State<DayReportPage> createState() => _DayReportPageState();
}

class _DayReportPageState extends State<DayReportPage> {
  final _note = TextEditingController();
  bool _sending = false, _seeded = false;
  @override
  void dispose() { _note.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => _Loader(
        title: 'Day report',
        path: '/hr/day-report',
        build: (ctx, d, reload) {
          if (!_seeded) { _note.text = '${d['note'] ?? ''}'; _seeded = true; }
          final s = _m(d['stats']);
          final tiles = [
            ('Calls', '${s['calls'] ?? 0}'), ('Connected', '${s['connected'] ?? 0}'), ('Follow-ups done', '${s['followups_done'] ?? 0}'), ('Pending', '${s['followups_pending'] ?? 0}'),
            ('New leads', '${s['new_leads'] ?? 0}'), ('Converted', '${s['conversions'] ?? 0}'), ('Sales', _inr(s['sales_amount'])), ('Worked', '${(((s['worked_minutes'] as num?) ?? 0) ~/ 60)}h ${(((s['worked_minutes'] as num?) ?? 0) % 60).round()}m'),
          ];
          return ListView(padding: const EdgeInsets.all(16), children: [
            Wrap(spacing: 8, runSpacing: 8, children: [for (final t in tiles) SizedBox(width: (MediaQuery.of(ctx).size.width - 40) / 2, child: Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t.$1, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)), Text(t.$2, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700))]))))]),
            const SizedBox(height: 12),
            TextField(controller: _note, maxLines: 4, maxLength: 2000, decoration: const InputDecoration(labelText: 'Your note — what went well, what is stuck', border: OutlineInputBorder())),
            Text(d['sent_at'] != null ? '✅ Sent. You can send it again after adding to it.' : 'Not sent yet — if you forget, it is sent for you at 8:30 pm on days you worked.', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: _sending ? null : () async {
                setState(() => _sending = true);
                try { await Api.raw.post('/hr/day-report', data: {'note': _note.text.trim().isEmpty ? null : _note.text.trim()}); if (ctx.mounted) _toast(ctx, 'Report sent.'); await reload(); }
                catch (e) { if (ctx.mounted) _toast(ctx, apiErrorMessage(e)); }
                if (mounted) setState(() => _sending = false);
              },
              child: Text(d['sent_at'] != null ? 'Send again' : 'Send report'),
            ),
          ]);
        },
      );
}

// ── Field visits ────────────────────────────────────────────────────────────────────────────────────────────────────────
class FieldVisitsPage extends StatelessWidget {
  const FieldVisitsPage({super.key});
  @override
  Widget build(BuildContext context) => _Loader(
        title: 'Field visits',
        path: '/leads/visits/route',
        query: {'date': _day(DateTime.now())},
        build: (ctx, d, _) {
          final v = _l(d['visits']);
          if (v.isEmpty) return ListView(children: const [SizedBox(height: 120), AppEmptyState(icon: Icons.explore_outlined, title: 'No visits today', subtitle: 'Check in from a lead\'s page.')]);
          String km(num m) => m >= 1000 ? '${(m / 1000).toStringAsFixed(1)} km' : '${m.round()} m';
          return ListView(padding: const EdgeInsets.all(12), children: [
            Padding(padding: const EdgeInsets.all(8), child: Text('${v.length} visits · ${km((d['total_m'] as num?) ?? 0)} route', style: const TextStyle(fontWeight: FontWeight.w700))),
            for (var i = 0; i < v.length; i++)
              Card(child: ListTile(
                onTap: () => ctx.push('/lead-detail/${v[i]['lead_id']}'),
                leading: CircleAvatar(child: Text('${i + 1}')),
                title: Text('${v[i]['name']}'),
                subtitle: Text('${DateFormat('h:mm a').format(DateTime.parse('${v[i]['at']}').toLocal())}${((v[i]['leg_m'] as num?) ?? 0) > 0 ? ' · ${km(v[i]['leg_m'] as num)} from previous' : ''}', style: const TextStyle(fontSize: 12)),
                trailing: IconButton(icon: const Icon(Icons.map_outlined), onPressed: () => launchUrl(Uri.parse('${v[i]['map']}'), mode: LaunchMode.externalApplication)),
              )),
          ]);
        },
      );
}

/// 📍 Check in at a lead's place: stamps the GPS position and logs a visit on the lead.
Future<void> checkInVisit(BuildContext context, int leadId) async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) { if (context.mounted) _toast(context, 'Turn on location to check in.'); return; }
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
    if (p == LocationPermission.denied || p == LocationPermission.deniedForever) { if (context.mounted) _toast(context, 'Allow location access to check in.'); return; }
    final pos = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 15)));
    await Api.raw.post('/leads/$leadId/visits', data: {'lat': pos.latitude, 'lng': pos.longitude, 'accuracy': pos.accuracy});
    if (context.mounted) _toast(context, '📍 Visit checked in.');
  } catch (e) { if (context.mounted) _toast(context, apiErrorMessage(e)); }
}

/// 💬 Pick a saved quick message, fill {name}/{staff}/{company}, open it in WhatsApp and log it on the lead.
Future<void> showQuickMessages(BuildContext context, {required int leadId, required String phone, required String name, String staff = '', String company = ''}) async {
  List<Map<String, dynamic>> rows = [];
  try { rows = _l(_m((await Api.raw.get('/leads/quick-messages')).data)['data']); } catch (e) { if (context.mounted) _toast(context, apiErrorMessage(e)); return; }
  if (!context.mounted) return;
  String fill(String t) => t.replaceAll(RegExp(r'\{name\}', caseSensitive: false), name.split(' ').first.isEmpty ? 'there' : name.split(' ').first).replaceAll(RegExp(r'\{staff\}', caseSensitive: false), staff).replaceAll(RegExp(r'\{company\}', caseSensitive: false), company);
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: rows.isEmpty
          ? const Padding(padding: EdgeInsets.all(32), child: Text('No quick messages set up yet — a lead manager adds them on the web app.', textAlign: TextAlign.center))
          : ListView(shrinkWrap: true, children: [
              for (final m in rows)
                ListTile(
                  title: Text('${m['title']}'),
                  subtitle: Text(fill('${m['body']}'), maxLines: 2, overflow: TextOverflow.ellipsis),
                  trailing: const Icon(Icons.send_rounded, color: Color(0xFF25D366)),
                  onTap: () async {
                    Navigator.pop(ctx);
                    await launchUrl(Uri.parse('https://wa.me/${phone.replaceAll(RegExp(r'\D'), '')}?text=${Uri.encodeComponent(fill('${m['body']}'))}'), mode: LaunchMode.externalApplication);
                    try { await Api.raw.post('/leads/$leadId/activities', data: {'kind': 'whatsapp', 'outcome': 'connected', 'notes': 'Sent quick message “${m['title']}”'}); } catch (_) {}
                  },
                ),
            ]),
    ),
  );
}

// ── Team Day Overview (team leaders / admins) ───────────────────────────────────────────────────────────────────────────
class TeamDayPage extends StatefulWidget {
  const TeamDayPage({super.key});
  @override
  State<TeamDayPage> createState() => _TeamDayPageState();
}

class _TeamDayPageState extends State<TeamDayPage> {
  DateTime _date = DateTime.now();
  int? _user;
  Map<String, dynamic>? _d;
  String? _err;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _d = null; _err = null; });
    try {
      final r = await Api.raw.get('/hr/team-day', queryParameters: {'date': _day(_date), if (_user != null) 'user_id': _user});
      if (mounted) setState(() => _d = _m(r.data));
    } catch (e) { if (mounted) setState(() => _err = apiErrorMessage(e)); }
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    final t = _m(d?['totals']);
    final rows = _l(d?['rows']);
    final staff = _l(d?['staff']);
    return Scaffold(
      appBar: AppBar(title: const Text('Team day overview'), actions: [
        IconButton(
          icon: const Icon(Icons.calendar_month_rounded),
          onPressed: () async {
            final p = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2024), lastDate: DateTime.now());
            if (p != null) { _date = p; _load(); }
          },
        ),
      ]),
      body: d == null
          ? Center(child: _err != null ? Padding(padding: const EdgeInsets.all(24), child: Text(_err!, textAlign: TextAlign.center)) : const CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(padding: const EdgeInsets.all(12), children: [
                Row(children: [
                  Expanded(child: Text(DateFormat('EEE, d MMM yyyy').format(_date), style: const TextStyle(fontWeight: FontWeight.w700))),
                  DropdownButton<int?>(
                    value: _user,
                    hint: const Text('All staff'),
                    items: [const DropdownMenuItem<int?>(value: null, child: Text('All staff')), for (final s in staff) DropdownMenuItem<int?>(value: (s['id'] as num).toInt(), child: Text('${s['name']}'))],
                    onChanged: (v) { _user = v; _load(); },
                  ),
                ]),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final k in [('Present', '${t['present'] ?? 0}/${t['staff'] ?? 0}'), ('Calls', '${t['calls'] ?? 0}'), ('Follow-ups done', '${t['followups_done'] ?? 0}'), ('New leads', '${t['new_leads'] ?? 0}'), ('Converted', '${t['conversions'] ?? 0}'), ('Sales', _inr(t['sales_amount']))])
                    SizedBox(width: (MediaQuery.of(context).size.width - 40) / 3, child: Card(child: Padding(padding: const EdgeInsets.all(10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(k.$1, style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary)), Text(k.$2, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))])))),
                ]),
                const SizedBox(height: 6),
                if (((t['untouched'] as num?) ?? 0) > 0 || ((t['overdue_followups'] as num?) ?? 0) > 0)
                  Text('⚠ ${t['untouched'] ?? 0} untouched new leads · ${t['overdue_followups'] ?? 0} overdue follow-ups', style: const TextStyle(fontSize: 12, color: Color(0xFFB45309))),
                for (final r in rows)
                  Card(
                    child: ExpansionTile(
                      title: Text('${r['name']}', style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('${_m(r['stats'])['calls']} calls · ${_m(r['stats'])['conversions']} converted · ${_inr(_m(r['stats'])['sales_amount'])}', style: const TextStyle(fontSize: 12)),
                      trailing: Icon(_m(r['attendance'])['clock_in_at'] != null ? Icons.check_circle_rounded : Icons.remove_circle_outline_rounded, color: _m(r['attendance'])['clock_in_at'] != null ? const Color(0xFF16A34A) : AppColors.textLight),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      expandedCrossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Follow-ups: ${_m(r['stats'])['followups_done']} done · ${_m(r['stats'])['followups_pending']} pending'),
                        Text('Leads: ${_m(r['leads'])['open']} open · ${_m(r['leads'])['untouched']} untouched · ${_m(r['leads'])['moved_today']} moved today · ${_m(r['leads'])['overdue_followups']} overdue follow-ups'),
                        Text('New: ${_m(r['stats'])['new_leads']} · Lost: ${_m(r['stats'])['lost']} · Connected: ${_m(r['stats'])['connected']}/${_m(r['stats'])['calls']}'),
                        Text('Day report: ${r['report_sent'] == true ? 'sent ✅' : 'not sent'}'),
                      ],
                    ),
                  ),
              ]),
            ),
    );
  }
}
