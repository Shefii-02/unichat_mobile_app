import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:unichat_mobile_app/core/api/sales_api.dart';
import 'package:unichat_mobile_app/core/router/shell_routes.dart';
import 'package:unichat_mobile_app/features/chat_channels/my_chats.dart';
import 'package:unichat_mobile_app/core/theme/mockup_palette.dart';
import 'package:unichat_mobile_app/features/modules/_shared.dart';
import 'package:unichat_mobile_app/features/workspace_home/ws_style.dart';
import 'package:url_launcher/url_launcher.dart';

/// GET /sales/team — the manager's control panel data (problems, lead pool, today, overall, people).
final salesTeamProvider = FutureProvider.autoDispose<Map<String, dynamic>>(
  (ref) => SalesTeamApi.panel(),
);

// Teamzo Sales Team design tokens (Home · Team view): indigo header, teal actions, soft tints with a dark number and a mid-tone label.
const _indigo = Color(0xFF231F5C);
const _teal = Color(0xFF2F7D73);
const _ink = Color(0xFF16151F);
const _grey = Color(0xFF5B5A6B);

/// (background, label / button colour, number colour)
typedef _Tone = (Color, Color, Color);
const _lav = (Color(0xFFEEEDFB), Color(0xFF5B4FC9), Color(0xFF2A2470));
const _peach = (Color(0xFFFBEDE7), Color(0xFF8A3B1E), Color(0xFF4A1D0E));
const _blue = (Color(0xFFE6F0FB), Color(0xFF1D4E89), Color(0xFF0E2A4D));
const _rose = (Color(0xFFFBE9E6), Color(0xFF8C2A1E), Color(0xFF4A140D));
const _green = (Color(0xFFE5F4EE), Color(0xFF1F6B4A), Color(0xFF0F3B28));
const _sand = (Color(0xFFFBF1DE), Color(0xFF7A4B12), Color(0xFF40270A));

/// Home → Team view: problems first, then the team's numbers, then the actions to fix them, then the people.
class SalesTeamPanel extends ConsumerWidget {
  /// Title row (Team leads · Me / Team), placed under the indigo block as in the mockup.
  const SalesTeamPanel({super.key, this.toggle});
  final Widget? toggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(salesTeamProvider);
    final d = dataOf(async);
    if (d == null) {
      return async.hasError
          ? WsLoadError(async.error, () => ref.invalidate(salesTeamProvider))
          : const Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          );
    }
    final h = asMap(d['header']) ?? {};
    final tgt = asMap(h['target']) ?? {};
    final need = asMap(d['needs_action']) ?? {};
    final pool = asMap(d['pool']) ?? {};
    final today = asMap(d['today']) ?? {};
    final overall = asMap(d['overall']) ?? {};
    final fu = asMap(today['followups']) ?? {};
    final conv = asMap(today['converted']) ?? {};
    final nw = asMap(today['new']) ?? {};
    final won = asMap(overall['won']) ?? {};
    final absent = asMap(need['absent_followups']) ?? {};
    final unas = asMap(need['unassigned']) ?? {};
    final pct = (n(tgt['progress']) ?? 0).toDouble();
    final perDay = n(tgt['per_day_needed']) ?? 0;
    final people = ((absent['people'] as List?) ?? const []).take(2).join(', ');
    void go(String kind) => context.push('/sales-team/$kind');
    Future<void> autoAssign() => _autoAssign(context, ref, null);
    void missed() => context.push('/call-logs?dir=missed&today=1');
    void soon(String what) => ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$what is on the web dashboard for now.')),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // indigo block: who is in, and the team target
        Container(
          // margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          decoration: const BoxDecoration(
            color: _indigo,
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF34307A),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: const Color(0xFF4ADE80),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Team today: ${fmtNum(h['in'])} of ${fmtNum(h['staff'])} in',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    Text(
                      '${h['date'] ?? ''}',
                      style: const TextStyle(
                        color: Color(0xFFC9C6F0),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF2D2970),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text.rich(
                          TextSpan(
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFFC9C6F0),
                            ),
                            children: [
                              TextSpan(
                                text: fmtMoney(tgt['achieved']),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              TextSpan(
                                text:
                                    ' of ${fmtMoney(tgt['target'])} · ${pct.round()}%',
                              ),
                            ],
                          ),
                        ),
                        Flexible(
                          child: Text(
                            perDay > 0
                                ? 'Team target · need ${fmtMoney(perDay)}/day'
                                : 'Team target',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFFC9C6F0),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: (pct / 100).clamp(0, 1).toDouble(),
                        minHeight: 6,
                        backgroundColor: const Color(0xFF4A45A0),
                        color: const Color(0xFFA5A0FF),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (toggle != null) toggle!,
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if ((n(absent['count']) ?? 0) > 0 ||
                  (n(unas['count']) ?? 0) > 0) ...[
                const _Label('NEEDS ACTION NOW', color: Color(0xFF912018)),
                const SizedBox(height: 8),
                if ((n(absent['count']) ?? 0) > 0)
                  _Alert(
                    _rose,
                    const Color(0xFF912018),
                    '${fmtNum(absent['count'])} follow-ups today · staff absent',
                    people.isEmpty
                        ? 'Owner not clocked in'
                        : '$people not clocked in',
                    'Reassign',
                    () => go('overdue'),
                  ),
                if ((n(absent['count']) ?? 0) > 0 &&
                    (n(unas['count']) ?? 0) > 0)
                  const SizedBox(height: 8),
                if ((n(unas['count']) ?? 0) > 0)
                  _Alert(
                    _sand,
                    _sand.$2,
                    '${fmtNum(unas['count'])} leads have no owner',
                    unas['oldest_at'] != null
                        ? 'Oldest waiting ${wsAgo('${unas['oldest_at']}')}'
                        : 'Waiting for an owner',
                    'Assign',
                    () => go('unassigned'),
                  ),
                const SizedBox(height: 14),
              ],
              _Group('LEAD POOL', [
                _Card(
                  _lav,
                  'Total leads',
                  fmtNum(pool['total']),
                  'all stages',
                  () => go('leads'),
                ),
                _Card(
                  _blue,
                  'Assigned',
                  fmtNum(pool['assigned']),
                  'to ${fmtNum(pool['assigned_people'])} people',
                  () => go('leads'),
                ),
                _Card(
                  _sand,
                  'No owner',
                  fmtNum(pool['no_owner']),
                  'open and lost, nobody owns',
                  () => go('no_owner'),
                ),
                _Card(
                  _rose,
                  'Unassigned',
                  fmtNum(pool['unassigned']),
                  'need an owner',
                  () => go('unassigned'),
                  btn: 'Assign',
                  onBtn: () => go('unassigned'),
                ),
                _Card(
                  _peach,
                  'Pending',
                  fmtNum(pool['pending']),
                  'not contacted yet',
                  () => go('pending'),
                  btn: 'Auto-assign',
                  onBtn: autoAssign,
                ),
                _Card(
                  _sand,
                  'Overdue',
                  fmtNum(pool['overdue']),
                  'follow-ups past due',
                  () => go('overdue'),
                  btn: 'Reassign',
                  onBtn: () => go('overdue'),
                ),
                _Card(
                  _rose,
                  'Absent staff',
                  fmtNum(pool['absent_staff_leads']),
                  'leads with staff not in · ${fmtNum(pool['absent_followups'])} follow-ups at risk',
                  () => go('absent_leads'),
                  btn: 'Reassign',
                  onBtn: () => go('absent_leads'),
                ),
              ]),
              const SizedBox(height: 14),
              _Group('TODAY', [
                _Card(
                  _blue,
                  'Follow-ups',
                  fmtNum(fu['total']),
                  '${fmtNum(fu['done'])} done · ${fmtNum(fu['left'])} left',
                  () => go('followups'),
                  btn: 'Open list',
                  onBtn: () => go('followups'),
                ),
                _Card(
                  _lav,
                  'Activities',
                  fmtNum(today['activities']),
                  'leads called, messaged or noted',
                  () => go('activity'),
                ),
                _Card(
                  _rose,
                  'Missed',
                  fmtNum(today['missed']),
                  'calls not answered',
                  missed,
                  btn: 'Call back',
                  onBtn: missed,
                ),
                _Card(
                  _green,
                  'Converted',
                  fmtNum(conv['count']),
                  '${fmtMoney(conv['value'])} won today',
                  () => go('converted'),
                ),
                _Card(
                  _sand,
                  'Lost today',
                  fmtNum(today['lost']),
                  'with reason',
                  () => go('lost'),
                ),
                _Card(
                  _peach,
                  'New leads',
                  fmtNum(nw['today']),
                  '${fmtNum(nw['yesterday'])} yesterday',
                  () => go('new'),
                ),
              ]),
              if (((asMap(d['inbox']) ?? {})['channels'] as List?)
                      ?.isNotEmpty ??
                  false) ...[
                const SizedBox(height: 14),
                _Group('INBOX · UNREAD', [
                  for (final c
                      in ((asMap(d['inbox']) ?? {})['channels'] as List)
                          .whereType<Map>())
                    _Card(
                      const {
                            'wa_chat': _green,
                            'wa_cloud': _green,
                            'instagram': _rose,
                            'messenger': _blue,
                            'widget': _lav,
                          }['${c['key']}'] ??
                          _lav,
                      '${c['label']}',
                      c['available'] == false ? '\u2014' : fmtNum(c['unread']),
                      c['available'] == false
                          ? 'could not load'
                          : (c['unit'] == 'conversations'
                              ? 'chats waiting for staff'
                              : '${fmtNum(c['chats'])} chats with unread'),
                      () => openChannel(context, ref, '${c['key']}'),
                    ),
                ]),
              ],
              const SizedBox(height: 14),
              _Group('OVERALL', [
                _Card(
                  _sand,
                  'Total lost',
                  fmtNum(overall['lost']),
                  'all time',
                  () => go('lost'),
                  btn: 'Review',
                  onBtn: () => context.goToRoute('/leads?stage=lost'),
                ),
                _Card(
                  _green,
                  'Total won',
                  fmtNum(won['count']),
                  '${fmtMoney(won['value'])} revenue',
                  () => go('converted'),
                ),
                _Card(
                  _lav,
                  'Conversion',
                  '${fmtNum(overall['conversion'])}%',
                  'won ÷ all leads',
                  () => context.goToRoute('/target'),
                ),
              ]),
              const SizedBox(height: 14),
              const _Label('TEAM ACTIONS'),
              const SizedBox(height: 8),
              Row(
                children: [
                  _Action(
                    Icons.person_add_alt_outlined,
                    'Assign',
                    const Color(0xFFEEEDFB),
                    const Color(0xFF3F37A8),
                    () => go('unassigned'),
                  ),
                  const SizedBox(width: 6),
                  _Action(
                    Icons.autorenew_rounded,
                    'Auto-assign',
                    const Color(0xFFE6F0FB),
                    const Color(0xFF1D4E89),
                    autoAssign,
                  ),
                  const SizedBox(width: 6),
                  _Action(
                    Icons.swap_horiz_rounded,
                    'Reassign',
                    const Color(0xFFFBE9E6),
                    const Color(0xFF8C2A1E),
                    () => go('overdue'),
                  ),
                  const SizedBox(width: 6),
                  _Action(
                    Icons.schedule_rounded,
                    'Follow-ups',
                    const Color(0xFFFFF4E5),
                    const Color(0xFF93370D),
                    () => go('followups'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  _Action(
                    Icons.calendar_today_outlined,
                    'Team day',
                    const Color(0xFFE5F4EE),
                    const Color(0xFF1F6B4A),
                    () => context.push('/team-day'),
                  ),
                  const SizedBox(width: 6),
                  _Action(
                    Icons.emoji_events_outlined,
                    'Ranking',
                    const Color(0xFFFBF1DE),
                    const Color(0xFF7A4B12),
                    () => context.goToRoute('/target'),
                  ),
                  const SizedBox(width: 6),
                  _Action(
                    Icons.chat_bubble_outline_rounded,
                    'Message team',
                    const Color(0xFFEEEDFB),
                    const Color(0xFF3F37A8),
                    () => context.push('/team-chat/new-group'),
                  ),
                  const SizedBox(width: 6),
                  _Action(
                    Icons.file_download_outlined,
                    'Export',
                    const Color(0xFFF1F2F6),
                    _ink,
                    () => soon('Export'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: const [
                  Text(
                    'Team members',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: _ink,
                    ),
                  ),
                  Text(
                    'calls · follow-ups · won',
                    style: TextStyle(fontSize: 11, color: _grey),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              for (final m in asRows(d['members']))
                _Member(
                  m,
                  onTap: () => context.push('/team-day?user=${m['id']}'),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Round-robin auto-assign: the unassigned ones (or just [leadIds]) go to staff in turn. Existing endpoint POST /leads/auto-assign.
Future<void> _autoAssign(
  BuildContext context,
  WidgetRef ref,
  List<int>? leadIds,
) async {
  final ok = await showDialog<bool>(
    context: context,
    builder:
        (c) => AlertDialog(
          title: const Text('Auto-assign leads?'),
          content: Text(
            leadIds == null
                ? 'Unassigned leads will be shared between staff in turn.'
                : '${leadIds.length} selected leads will be shared between staff in turn.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Auto-assign'),
            ),
          ],
        ),
  );
  if (ok != true || !context.mounted) return;
  final m = ScaffoldMessenger.of(context);
  try {
    final res = await Api.post(
      '/leads/auto-assign',
      data: {
        'strategy': 'round_robin',
        if (leadIds != null) 'lead_ids': leadIds,
      },
    );
    m.showSnackBar(SnackBar(content: Text('${res['message'] ?? 'Done'}')));
    ref.invalidate(salesTeamProvider);
  } catch (e) {
    m.showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text, {this.color = _grey});
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w700,
      color: color,
      letterSpacing: 0.5,
    ),
  );
}

/// A full-width "needs action" card: what is wrong, who, and one button that fixes it.
class _Alert extends StatelessWidget {
  const _Alert(
    this.tone,
    this.btn,
    this.title,
    this.sub,
    this.button,
    this.onTap,
  );
  final _Tone tone;
  final Color btn;
  final String title, sub, button;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: tone.$1,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: tone.$3,
                ),
              ),
              const SizedBox(height: 2),
              Text(sub, style: TextStyle(fontSize: 12, color: tone.$2)),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Semantics(
          button: true,
          label: button,
          child: GestureDetector(
            onTap: onTap,
            behavior: HitTestBehavior.opaque,
            child: Container(
              height: 44,
              alignment: Alignment.center,
              child: Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: btn,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  button,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _Card {
  const _Card(
    this.tone,
    this.label,
    this.value,
    this.sub,
    this.onTap, {
    this.btn,
    this.onBtn,
  });
  final _Tone tone;
  final String label, value, sub;
  final VoidCallback onTap;
  final String? btn;
  final VoidCallback? onBtn;
}

class _Group extends StatelessWidget {
  const _Group(this.title, this.cards);
  final String title;
  final List<_Card> cards;
  @override
  Widget build(BuildContext context) {
    const gap = 8.0;
    final w = (MediaQuery.of(context).size.width - 32 - gap * 2) / 3;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Label(title),
        const SizedBox(height: 8),
        Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final c in cards)
              Container(
                width: w,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: c.tone.$1,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: c.onTap,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              c.value,
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w700,
                                color: c.tone.$3,
                              ),
                            ),
                          ),
                          Text(
                            c.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: c.tone.$2,
                            ),
                          ),
                          Text(
                            c.sub,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11, color: c.tone.$2),
                          ),
                        ],
                      ),
                    ),
                    if (c.btn != null)
                      GestureDetector(
                        onTap: c.onBtn,
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          margin: const EdgeInsets.only(top: 6),
                          height: 28,
                          width: double.infinity,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: c.tone.$2,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            c.btn!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Action extends StatelessWidget {
  const _Action(this.icon, this.label, this.bg, this.fg, this.onTap);
  final IconData icon;
  final String label;
  final Color bg, fg;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(2, 10, 2, 8),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Icon(icon, size: 20, color: fg),
              const SizedBox(height: 5),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Member extends StatelessWidget {
  const _Member(this.m, {required this.onTap});
  final Map<String, dynamic> m;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final inn = m['status'] == 'in';
    final name = '${m['name'] ?? ''}';
    final ini =
        name
            .trim()
            .split(RegExp(r'\s+'))
            .where((e) => e.isNotEmpty)
            .take(2)
            .map((e) => e[0].toUpperCase())
            .join();
    final done = n(m['followups_done']) ?? 0, due = n(m['followups_due']) ?? 0;
    final (String?, Color, Color) tag = switch ('${m['tag']}') {
      'top' => ('Top today', const Color(0xFFE5F4EE), const Color(0xFF1F6B4A)),
      'overdue' => (
        '${fmtNum(m['overdue'])} overdue',
        const Color(0xFFFBE9E6),
        const Color(0xFF8C2A1E),
      ),
      'not_in' => ('Not in', const Color(0xFFF1F2F6), _grey),
      _ => (null, Colors.transparent, Colors.transparent),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFECEBFB),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        ini,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF3F37A8),
                        ),
                      ),
                    ),
                    Positioned(
                      right: -1,
                      bottom: -1,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color:
                              inn
                                  ? const Color(0xFF22A06B)
                                  : const Color(0xFF9A99A8),
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _ink,
                        ),
                      ),
                      Text(
                        '${fmtNum(m['calls'])} calls · ${fmtNum(done)}/${fmtNum(done + due)} · ${(n(m['won']) ?? 0) > 0 ? '${fmtNum(m['won'])} won' : '—'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11, color: _grey),
                      ),
                    ],
                  ),
                ),
                if (tag.$1 != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: tag.$2,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      tag.$1!,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: tag.$3,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Drill-down list behind a Team card (GET /sales/team/{kind}). Shared layout: coloured header, lead cards, pinned bottom bar.
class SalesTeamListPage extends ConsumerStatefulWidget {
  const SalesTeamListPage({super.key, required this.kind});
  final String kind;
  @override
  ConsumerState<SalesTeamListPage> createState() => _SalesTeamListPageState();
}

class _SalesTeamListPageState extends ConsumerState<SalesTeamListPage> {
  static const _meta = <String, (String, Color, bool)>{
    // title, header colour, rows can be ticked and (re)assigned
    'leads': ('Team leads', _indigo, true),
    'unassigned': ('Unassigned leads', Color(0xFFB54708), true),
    'pending': ('Team pending', Color(0xFF8A3B1E), true),
    'overdue': ('Team overdue', Color(0xFF912018), true),
    'followups': ('Team follow-ups', Color(0xFF1D4E89), true),
    'activity': ('Team activity', Color(0xFF3F37A8), false),
    'converted': ('Team converted', Color(0xFF1F6B4A), false),
    'lost': ('Team lost', Color(0xFF4B4A5C), true),
    'new': ('Untouched new leads', Color(0xFF3F37A8), true),
    'no_owner': ('Leads with no owner', Color(0xFF7A4B12), true),
    'absent_leads': ('Leads of absent staff', Color(0xFF8C2A1E), true),
  };

  final List<Map<String, dynamic>> _items = [];
  final Set<int> _sel = {};
  bool _loading = true, _more = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool more = false}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await SalesTeamApi.list(
        widget.kind,
        offset: more ? _items.length : 0,
        limit: 20,
      );
      final rows = res.items;
      if (!mounted) return;
      setState(() {
        if (!more) _items.clear();
        _items.addAll(rows);
        _more = res.hasMore;
      });
    } catch (e) {
      if (mounted) setState(() => _error = apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _launch(String url) async {
    final u = Uri.tryParse(url);
    if (u != null) await launchUrl(u, mode: LaunchMode.externalApplication);
  }

  Future<void> _assign(List<int> leadIds) async {
    if (leadIds.isEmpty) return;
    List<Rec> staff;
    try {
      staff = await Api.list('/staff');
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
      return;
    }
    if (!mounted) return;
    int? to;
    final ok = await showFormSheet(
      context,
      title:
          'Assign ${leadIds.length} lead${leadIds.length == 1 ? '' : 's'} to',
      submitLabel: 'Assign ${leadIds.length}',
      fields:
          (ctx) => [
            FSelect<Rec>(
              label: 'Staff',
              options: staff,
              labelOf: (s) => str(s['name']),
              onSaved: (s) => to = s?['id'] as int?,
            ),
          ],
      onSubmit:
          () => Api.post(
            '/leads/bulk-assign',
            data: {'lead_ids': leadIds, 'staff_id': to},
          ),
    );
    if (ok) {
      _sel.clear();
      ref.invalidate(salesTeamProvider);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final (title, color, pick) = _meta[widget.kind] ?? ('Team', _indigo, false);
    final ids =
        _items
            .map((e) => n(e['lead_id'])?.toInt())
            .whereType<int>()
            .toSet()
            .toList();
    final target =
        _sel.isEmpty
            ? (widget.kind == 'unassigned' || widget.kind == 'new'
                ? ids
                : <int>[])
            : _sel.toList();
    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F8),
      appBar: AppBar(
        backgroundColor: color,
        foregroundColor: Colors.white,
        title: Text(title),
        leading: BackButton(onPressed: () => context.pop()),
      ),
      body:
          _error != null && _items.isEmpty
              ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!),
                    TextButton(onPressed: _load, child: const Text('Retry')),
                  ],
                ),
              )
              : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  children: [
                    if (_loading && _items.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    if (!_loading && _items.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(child: Text('Nothing here — nice.')),
                      ),
                    for (final it in _items) _row(it, color, pick),
                    if (_more)
                      Center(
                        child: TextButton(
                          onPressed: _loading ? null : () => _load(more: true),
                          child: Text(_loading ? 'Loading…' : 'Load more'),
                        ),
                      ),
                  ],
                ),
              ),
      bottomNavigationBar:
          !pick
              ? null
              : SafeArea(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: context.lineColor)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed:
                              ids.isEmpty
                                  ? null
                                  : () => _autoAssign(
                                    context,
                                    ref,
                                    target.isEmpty ? ids : target,
                                  ).then((_) => _load()),
                          child: const Text('Auto-assign'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: _teal,
                            minimumSize: const Size.fromHeight(46),
                          ),
                          onPressed:
                              target.isEmpty ? null : () => _assign(target),
                          child: Text(
                            _sel.isEmpty
                                ? 'Assign all ${target.length}'
                                : 'Assign ${_sel.length} to…',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
    );
  }

  Widget _row(Map<String, dynamic> it, Color color, bool pick) {
    final lid = n(it['lead_id'])?.toInt();
    final sel = lid != null && _sel.contains(lid);
    final phone = '${it['phone'] ?? ''}';
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final at = '${it['at'] ?? ''}';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border(
          left: BorderSide(color: sel ? _teal : color, width: 4),
          top: BorderSide(color: sel ? _teal : Colors.transparent),
          right: BorderSide(color: sel ? _teal : Colors.transparent),
          bottom: BorderSide(color: sel ? _teal : Colors.transparent),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap:
            lid == null
                ? null
                : () =>
                    pick && _sel.isNotEmpty
                        ? setState(() => sel ? _sel.remove(lid) : _sel.add(lid))
                        : context.push('/lead-detail/$lid'),
        onLongPress:
            !pick || lid == null
                ? null
                : () => setState(() => sel ? _sel.remove(lid) : _sel.add(lid)),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              WsAvatar('${it['name'] ?? ''}'),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${it['title'] ?? ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${it['subtitle'] ?? ''}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: context.mutedColor,
                      ),
                    ),
                    if (at.isNotEmpty)
                      Text(
                        wsAgo(at),
                        style: TextStyle(
                          fontSize: 10.5,
                          color: context.mutedColor,
                        ),
                      ),
                  ],
                ),
              ),
              if (phone.isNotEmpty) ...[
                IconButton(
                  tooltip: 'Call',
                  onPressed: () => _launch('tel:$phone'),
                  icon: const Icon(Icons.call_outlined, color: _teal),
                ),
                IconButton(
                  tooltip: 'WhatsApp',
                  onPressed: () => _launch('https://wa.me/$digits'),
                  icon: const Icon(
                    Icons.chat_outlined,
                    color: Color(0xFF25A35A),
                  ),
                ),
              ],
              if (pick && lid != null)
                Checkbox(
                  value: sel,
                  activeColor: _teal,
                  onChanged:
                      (v) => setState(
                        () => v == true ? _sel.add(lid) : _sel.remove(lid),
                      ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
