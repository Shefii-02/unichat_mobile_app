import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unichat_mobile_app/core/permissions/permission_guard.dart';
import 'package:unichat_mobile_app/core/router/shell_routes.dart';
import 'package:unichat_mobile_app/core/theme/mockup_palette.dart';
import 'package:unichat_mobile_app/features/attendance/attendance_actions.dart';
import 'package:unichat_mobile_app/features/attendance/attendance_gate.dart';
import 'package:unichat_mobile_app/features/modules/module_providers.dart';
import 'package:unichat_mobile_app/features/chat_channels/my_chats.dart';
import 'package:unichat_mobile_app/features/leads/presentation/pages/leads_page.dart';
import 'package:unichat_mobile_app/features/sales_tools/sales_team_pages.dart';
import 'package:unichat_mobile_app/features/workspace_home/sales_feed.dart';
import 'package:unichat_mobile_app/features/workspace_home/sales_home_prefs.dart';
import 'package:unichat_mobile_app/features/workspace_home/ws_style.dart';

/// Sales workspace Home. A plain sales member sees their own day (My leads, follow-ups, calls); a team head / manager gets a My | Team switch.
class SalesBody extends ConsumerStatefulWidget {
  const SalesBody({super.key});
  @override
  ConsumerState<SalesBody> createState() => _SalesBodyState();
}

class _SalesBodyState extends ConsumerState<SalesBody> {
  bool _team = false;

  @override
  Widget build(BuildContext context) {
    final head =
        PermissionGuard.isManager ||
        PermissionGuard.can('staff.view') ||
        PermissionGuard.can('hr.manage');
    // if (!head) return const _SalesStaff(toggle: ClockStrip());
    final toggle = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _team ? 'Team leads' : 'My leads',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _Pill('Me', !_team, () => setState(() => _team = false)),
              const SizedBox(width: 6),
              _Pill('Team', _team, () => setState(() => _team = true)),
            ],
          ),
        ),
      ],
    );
    return _team ? SalesTeamPanel(toggle: toggle) : _SalesStaff(toggle: toggle);
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.label, this.selected, this.onTap);
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        alignment: Alignment.center,
        child: Container(
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF231F5C) : Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color:
                  selected ? const Color(0xFF231F5C) : const Color(0xFFD8D9E3),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : const Color(0xFF16151F),
            ),
          ),
        ),
      ),
    ),
  );
}

class _SalesStaff extends ConsumerWidget {
  /// The "My leads | Me / Team" title row, shown right under the target summary (team heads only).
  const _SalesStaff({this.toggle});
  final Widget? toggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(wsHomeProvider('sales'));
    final d = dataOf(async);
    final me = dataOf(ref.watch(dashboardMeProvider));
    final target = asMap(me?['sales_target']);
    final rank = asMap(me?['rank']);
    final pct = (n(target?['progress']) ?? 0).toDouble();

    Widget action(IconData icon, String label, Tint t, VoidCallback onTap) =>
        Expanded(
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: t.$1,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Icon(icon, size: 20, color: t.$2),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: t.$3,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(0, 10, 0, 22),
          width: double.infinity,
          decoration: const BoxDecoration(color: M.heroBg),
          child: ClockStrip(),
        ),
        // SizedBox(height: 12),
        if (async.hasError && d == null)
          WsLoadError(
            async.error,
            () => ref.invalidate(wsHomeProvider('sales')),
          ),
        WsSummary(
          title: 'My target · this month',
          value: fmtMoney(target?['achieved']),
          suffix: 'of ${fmtMoney(target?['target'])} · ${pct.round()}%',
          badge:
              rank?['position'] != null
                  ? 'Rank #${rank!['position']} in team'
                  : null,
          progress: pct / 100,
          footer:
              target?['remaining'] != null
                  ? '${fmtMoney(target?['remaining'])} to go'
                      '${(n(target?['need_per_day']) ?? 0) > 0 ? ' · need ${fmtMoney(target?['need_per_day'])}/day for ${target?['days_left']} days' : ''}'
                  : null,
        ),
        if (toggle != null) toggle!,
        const WsAttendance(afterPunchOnly: true),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Row(
            children: [
              action(
                Icons.today_rounded,
                'My day',
                tintAmber,
                () => context.push('/my-day'),
              ),
              const SizedBox(width: 8),
              action(
                Icons.person_add_alt_1_rounded,
                'Add lead',
                tintLavender,
                () async {
                  final saved = await showNewLeadSheet(context);
                  if (!saved || !context.mounted) return;
                  // refresh once the sheet has fully left the screen — rebuilding the Home underneath a closing route trips Flutter's tree asserts
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (context.mounted)
                      ref.invalidate(wsHomeProvider('sales'));
                  });
                },
              ),
              const SizedBox(width: 8),
              action(
                Icons.event_available_outlined,
                'Follow-ups',
                tintBlue,
                () => context.goToRoute(
                  '/leads?stage=follow_up',
                ), // the Leads screen's Follow-up tab
              ),
              const SizedBox(width: 8),
              action(
                Icons.call_outlined,
                'Log call',
                tintGreen,
                () => context.push('/call-logs'),
              ),
            ],
          ),
        ),
        // My chats by channel — round icons with how many are assigned to me; tap for the list (a number / account picker first when there are several).
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final (icon, label, key, tint) in [
                (Icons.cloud_done_rounded, 'WA Cloud', 'wa_cloud', tintGreen),
                (Icons.chat_rounded, 'WA Chat', 'wa_chat', tintGreen),
                (Icons.camera_alt_rounded, 'Instagram', 'instagram', tintPeach),
                (Icons.messenger_rounded, 'Messenger', 'messenger', tintBlue),
                (Icons.web_rounded, 'Web widget', 'widget', tintLavender),
              ])
                _RoundCount(
                  icon: icon,
                  label: label,
                  count: ref
                      .watch(myChatChannelsProvider)
                      .maybeWhen(
                        data: (m) => m[key]?.total ?? 0,
                        orElse: () => 0,
                      ),
                  tint: tint,
                  onTap: () => openChannel(context, ref, key),
                ),
            ],
          ),
        ),
        // Today at a glance — three cards per row
        _StatGrid(detail: ref.watch(salesStatStyleProvider) == 'detail', [
          for (final c
              in dataOf(ref.watch(salesDashboardProvider)) ??
                  const <Map<String, dynamic>>[])
            (
              '${c['title']}',
              _figure(c, ref.watch(salesStatStyleProvider) == 'detail'),
              ref.watch(salesStatStyleProvider) == 'detail'
                  ? '${c['caption']}'
                  : '',
              _tintOf('${c['tint']}'),
              () => context.goToRoute(_routeOf(asMap(c['redirect']))),
              wide: c['wide'] == true,
            ),
        ]),
        SalesFeed(onChanged: () => ref.invalidate(wsHomeProvider('sales'))),
        const SizedBox(height: 12),
      ],
    );
  }
}

/// A round icon with its label underneath and the count floating at the top right (hidden when 0).
class _RoundCount extends StatelessWidget {
  const _RoundCount({
    required this.icon,
    required this.label,
    required this.count,
    required this.tint,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final int count;
  final Tint tint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkResponse(
      onTap: onTap,
      radius: 40,
      child: SizedBox(
        width: 62,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: tint.$1,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: tint.$2, size: 24),
                ),
                if (count > 0)
                  Positioned(
                    top: -4,
                    right: -6,
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: 20,
                        minHeight: 20,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEF4444),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: Theme.of(context).colorScheme.surface,
                          width: 2,
                        ),
                      ),
                      child: Text(
                        count > 99 ? '99+' : '$count',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: tint.$3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Stat tiles in the Teamzo mockup look: three per row, big number, bold label, small sub-line; `wide: true` spans two columns.
/// The pastel colour a card asks for by name.
/// The big figure of a stat card: just the main number, or "main / second" in the detailed style.
String _figure(Map<String, dynamic> c, bool detail) {
  final p = n(asMap(c['primary'])?['value']);
  final q = n(asMap(c['secondary'])?['value']);
  if (p == null) return '${c['display'] ?? '—'}';
  return detail && q != null ? '$p/$q' : '$p';
}

Tint _tintOf(String name) => switch (name) {
  'peach' => tintPeach,
  'blue' => tintBlue,
  'red' => tintRed,
  'green' => tintGreen,
  'sand' => tintSand,
  _ => tintLavender,
};

/// `{route: '/leads', query: {stage: 'new'}}` -> `/leads?stage=new`
String _routeOf(Map<String, dynamic>? r) {
  final q = asMap(r?['query']) ?? const <String, dynamic>{};
  return Uri(
    path: '${r?['route'] ?? '/leads'}',
    queryParameters:
        q.isEmpty ? null : {for (final e in q.entries) e.key: '${e.value}'},
  ).toString();
}

class _StatGrid extends StatelessWidget {
  const _StatGrid(this.items, {this.detail = false});
  final List<WsCard3> items;

  /// false = just the number and the title; true = "number / number" with the description underneath.
  final bool detail;
  @override
  Widget build(BuildContext context) {
    const gap = 8.0;
    final w = (MediaQuery.of(context).size.width - 32 - gap * 2) / 3;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final t in items)
            GestureDetector(
              onTap: t.$5,
              child: Container(
                width: t.wide ? w * 2 + gap : w,
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 9),
                decoration: BoxDecoration(
                  color: t.$4.$1,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        t.$2,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          color: t.$4.$3,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      t.$1,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: t.$4.$2,
                      ),
                    ),
                    if (t.$3.isNotEmpty)
                    Text(
                      t.$3,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: t.$4.$2),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One-line "Clocked in 09:02 · 6h 10m worked [Clock out]" strip, shown on both the Me and Team views of the Sales Home.
class ClockStrip extends ConsumerStatefulWidget {
  const ClockStrip({super.key});
  @override
  ConsumerState<ClockStrip> createState() => _ClockStripState();
}

class _ClockStripState extends ConsumerState<ClockStrip> {
  Timer? _tick;
  int _base = -1;
  DateTime _baseAt = DateTime.now();

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  static String _hm(int m) => '${m ~/ 60}h ${m % 60}m';

  @override
  Widget build(BuildContext context) {
    if (!PermissionGuard.entitled('hr')) return const SizedBox.shrink();
    final me = dataOf(ref.watch(hrAttendanceMeProvider));
    if (me == null) return const SizedBox.shrink();
    final today = asMap(me['today']);
    final settings = asMap(me['settings']) ?? <String, dynamic>{};
    final onBreak = me['open_break'] != null;
    final inAt = DateTime.tryParse('${today?['clock_in_at'] ?? ''}')?.toLocal();
    final working = inAt != null && today?['clock_out_at'] == null;
    final done = today?['clock_out_at'] != null;

    // the server's worked figure at load + minutes since (only while working, not on a break)
    final server = (n(today?['worked_minutes']) ?? 0).toInt();
    if (server != _base) {
      _base = server;
      _baseAt = DateTime.now();
    }
    final worked =
        server +
        (working && !onBreak
            ? DateTime.now().difference(_baseAt).inMinutes
            : 0);

    final String text;
    final Color dot;
    final String label;
    final VoidCallback onTap;
    if (onBreak) {
      text = 'On a break · ${_hm(worked)} worked';
      dot = const Color(0xFFFBBF24);
      label = 'End break';
      onTap = () => _run('break_end', settings);
    } else if (working) {
      text =
          'Clocked in ${time12(today?['clock_in_at'])} · ${_hm(worked)} worked';
      dot = const Color(0xFF4ADE80);
      label = 'Clock out';
      onTap = () => _run('clock_out', settings);
    } else if (done) {
      text = 'Day done · ${_hm(worked)} worked';
      dot = const Color(0xFF9CA3AF);
      label = 'My attendance';
      onTap = () => context.goToRoute('/attendance');
    } else {
      text = 'Not clocked in yet';
      dot = const Color(0xFFFBBF24);
      label = 'Clock in';
      onTap = () => _run('clock_in', settings);
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
        decoration: BoxDecoration(
          color: const Color(0xFF34307A),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => context.goToRoute('/attendance'),
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: Colors.white),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: onTap,
              child: Container(
                height: 32,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF231F5C),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _run(String action, Map<String, dynamic> settings) async {
    final ok = await attendanceAction(
      context,
      action: action,
      settings: settings,
    );
    if (!ok) return;
    ref.invalidate(hrAttendanceMeProvider);
    ref.invalidate(dashboardMeProvider);
    ref.invalidate(attendanceCalendarProvider);
    ref.read(attendanceGateProvider.notifier).refresh();
  }
}
