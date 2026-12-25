import 'package:unichat_mobile_app/core/constants/api_constants.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:unichat_mobile_app/core/theme/mockup_palette.dart';
import 'package:unichat_mobile_app/core/widgets/app_avatar.dart';
import 'package:unichat_mobile_app/features/attendance/attendance_actions.dart';
import 'package:unichat_mobile_app/features/attendance/widgets/swipe_action_button.dart';
import 'package:unichat_mobile_app/features/attendance/attendance_gate.dart';
import 'package:unichat_mobile_app/features/attendance/leave_request.dart';
import 'package:unichat_mobile_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:unichat_mobile_app/features/modules/_shared.dart';
import 'package:unichat_mobile_app/features/modules/module_providers.dart';

/// Full-screen gate shown instead of any tab/page whenever the signed-in user
/// hasn't clocked in yet today, or is on an open break. No bottom nav, no
/// header tabs, and — wrapped in [PopScope] — no system-back / swipe-back
/// escape hatch back to whatever screen sits underneath it on the stack;
/// clocking in / ending the break (or signing out) are the only ways out.
class ClockInRequiredPage extends ConsumerWidget {
  const ClockInRequiredPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gate = ref.watch(attendanceGateProvider);
    final meAsync = ref.watch(hrAttendanceMeProvider);
    final settings = meAsync.maybeWhen(
      data:
          (d) =>
              (d['settings'] is Map)
                  ? (d['settings'] as Map).cast<String, dynamic>()
                  : <String, dynamic>{},
      orElse: () => <String, dynamic>{},
    );
    final today = meAsync.maybeWhen(
      data:
          (d) =>
              (d['today'] is Map)
                  ? (d['today'] as Map).cast<String, dynamic>()
                  : null,
      orElse: () => null,
    );
    final openBreak = meAsync.maybeWhen(
      data:
          (d) =>
              (d['open_break'] is Map)
                  ? (d['open_break'] as Map).cast<String, dynamic>()
                  : null,
      orElse: () => null,
    );
    final user = ref.watch(authProvider).value;
    final from = GoRouterState.of(context).uri.queryParameters['from'];

    if (!gate.loaded) {
      return const PopScope(
        canPop: false,
        child: Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }

    if (!gate.blocks) {
      // Resolved elsewhere (e.g. another tab already actioned it) — leave.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          context.go((from != null && from.isNotEmpty) ? from : '/home');
        }
      });
      return const PopScope(
        canPop: false,
        child: Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }

    final onBreak = gate.onBreak;
    final theme = Theme.of(context);

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Who this is — the same plain header as the employee profile: name, then one muted line.
                  _Enter(
                    child: _WhoRow(
                      name: user?.name ?? '',
                      phone: user?.phone ?? '',
                      avatar: resolveStorageUrl(user?.avatar),
                      onBreak: onBreak,
                    ),
                  ),
                  const SizedBox(height: 32),
                  _Enter(
                    delay: 100,
                    child: Text(
                      onBreak ? "You're on a break" : 'Start your day',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    onBreak
                        ? 'End your break to keep using the app.'
                        : 'You need to clock in before you can use the app today.',
                    style: TextStyle(color: context.mutedColor, height: 1.4),
                  ),
                  const SizedBox(height: 22),
                  _Enter(
                    delay: 200,
                    child: _LiveClock(date: _dateLabel(today)),
                  ),
                  const SizedBox(height: 20),
                  _Enter(delay: 300, child: _DetailsCard(onBreak: onBreak)),
                  SizedBox(height: onBreak ? 20 : 0),
                  // Always present (never `if (...) ...` inserted/removed from this Column) —
                  // `openBreak` comes from `meAsync`, a *different* async provider from `gate`
                  // (already resolved by the time we reach this build, per the early-return
                  // above) that can still be loading when this page first mounts. Inserting a
                  // widget into the list the instant it resolves — at the same moment other
                  // providers on other screens are also settling — is exactly what previously
                  // tripped Flutter's semantics-flush assertion ("!semantics.parentDataDirty").
                  // Visibility keeps the child in the tree throughout; only its visibility (and
                  // the SizedBox height above) change with the data.
                  Visibility(
                    visible: onBreak && openBreak?['start_at'] != null,
                    maintainState: true,
                    maintainAnimation: true,
                    maintainSize: false,
                    child: _BreakInfoCard(
                      startAt: (openBreak?['start_at'] as String?) ?? '',
                    ),
                  ),
                  const SizedBox(height: 28),
                  _Enter(
                    delay: 360,
                    child: SizedBox(
                      width: double.infinity,
                      child: SwipeActionButton(
                        label: onBreak ? 'End break' : 'Clock in',
                        icon:
                            onBreak
                                ? Icons.play_arrow_rounded
                                : Icons.login_rounded,
                        color: Theme.of(context).colorScheme.primary,
                        height: 54,
                        onSwipe:
                            () => _act(
                              context,
                              ref,
                              onBreak: onBreak,
                              from: from,
                              settings: settings,
                            ),
                      ),
                    ),
                  ),
                  if (!onBreak) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => requestLeave(context, ref),
                        icon: const Icon(Icons.beach_access_rounded),
                        label: const Text('Request leave instead'),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Center(
                    child: TextButton(
                      onPressed: () async {
                        if (!await confirm(
                          context,
                          title: 'Sign out?',
                          message: 'You will need to sign back in.',
                          destructive: true,
                          confirmLabel: 'Sign out',
                        )) {
                          return;
                        }
                        await ref
                            .read(authProvider.notifier)
                            .logout(clearAppLock: true);
                      },
                      child: const Text('Sign out instead'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _act(
    BuildContext context,
    WidgetRef ref, {
    required bool onBreak,
    required Map<String, dynamic> settings,
    String? from,
  }) async {
    final ok = await attendanceAction(
      context,
      action: onBreak ? 'break_end' : 'clock_in',
      settings: settings,
    );
    // Re-read today's attendance and WAIT for it before leaving — otherwise Home opens on the copy cached at login
    // ("not clocked in") and keeps showing the Clock in swipe after the person already clocked in.
    ref.invalidate(dashboardMeProvider);
    ref.invalidate(attendanceCalendarProvider);
    try {
      final _ = await ref.refresh(hrAttendanceMeProvider.future);
    } catch (_) {}
    // Refresh regardless of `ok` — a failure like "Already clocked in today"
    // means our cached gate state was stale, not that the user is still
    // blocked, so re-check rather than leaving them stuck on this page.
    await ref.read(attendanceGateProvider.notifier).refresh();
    if (!context.mounted) return;
    if (ok || !ref.read(attendanceGateProvider).blocks) {
      context.go((from != null && from.isNotEmpty) ? from : '/home');
    }
  }
}

/// The time right now, ticking every second (h:mm:ss am/pm), with the date under it.
class _LiveClock extends StatefulWidget {
  const _LiveClock({required this.date});
  final String date;

  @override
  State<_LiveClock> createState() => _LiveClockState();
}

class _LiveClockState extends State<_LiveClock> {
  Timer? _t;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Column(
      children: [
        Text(
          DateFormat('h:mm:ss a').format(_now),
          key: const ValueKey('live-clock'),
          style: TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w800,
            color: primary,
            letterSpacing: 0.5,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          widget.date,
          style: TextStyle(
            color: context.mutedColor,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

/// Prefers the server's own `work_date` for the row this gate is showing (so this never
/// disagrees with the day the actual clock-in/break data belongs to), only falling back to
/// the device's local date when there's no row yet at all (nothing clocked in today).
String _dateLabel(Map<String, dynamic>? today) {
  final raw = today?['work_date'];
  final parsed = raw != null ? DateTime.tryParse('$raw') : null;
  return DateFormat('EEEE, d MMMM').format(parsed ?? DateTime.now());
}

/// Break-in time plus a live-ticking "time on break so far" — reassures someone staring at
/// this blocking screen that the app knows exactly when their break started and is counting,
/// rather than just a static "you're on a break" with no numbers.
class _BreakInfoCard extends StatefulWidget {
  const _BreakInfoCard({required this.startAt});
  final String startAt;

  @override
  State<_BreakInfoCard> createState() => _BreakInfoCardState();
}

class _BreakInfoCardState extends State<_BreakInfoCard> {
  Timer? _ticker;
  Duration _elapsed = Duration.zero;
  DateTime? _start;

  @override
  void initState() {
    super.initState();
    _start = DateTime.tryParse(widget.startAt)?.toLocal();
    _tick();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    if (_start == null) return;
    final elapsed = DateTime.now().difference(_start!);
    if (mounted)
      setState(() => _elapsed = elapsed.isNegative ? Duration.zero : elapsed);
  }

  @override
  void didUpdateWidget(covariant _BreakInfoCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.startAt != widget.startAt) {
      _start = DateTime.tryParse(widget.startAt)?.toLocal();
      _tick();
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String _hms(Duration d) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: M.amberBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Column(
            children: [
              Text(
                'Break in',
                style: TextStyle(
                  fontSize: 11,
                  color: M.amberMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                time12(widget.startAt),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: M.amberTitle,
                ),
              ),
            ],
          ),
          Container(
            width: 1,
            height: 32,
            color: M.amberMuted.withValues(alpha: 0.25),
          ),
          Column(
            children: [
              Text(
                'Total time',
                style: TextStyle(
                  fontSize: 11,
                  color: M.amberMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _hms(_elapsed),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: M.amberTitle,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Greeting for the current hour, plus an emoji to match.
({String text, String emoji}) _greeting(bool onBreak) {
  if (onBreak) return (text: 'Welcome back', emoji: '👋');
  final h = DateTime.now().hour;
  if (h < 12) return (text: 'Good morning', emoji: '🌅');
  if (h < 17) return (text: 'Good afternoon', emoji: '☀️');
  return (text: 'Good evening', emoji: '🌙');
}

const _quotes = <String>[
  'The secret of getting ahead is getting started.',
  'Small steps every day lead to big results.',
  'Today is a new chance to do your best work.',
  'Great things never come from comfort zones.',
  'Dream big. Start small. Act now.',
  'Success is the sum of small efforts repeated daily.',
  'Your only limit is you. Make today count!',
  'Discipline is choosing what you want most over what you want now.',
  'Believe you can, and you are halfway there.',
  'Make today so good that yesterday gets jealous.',
];

/// Same quote all day (changes tomorrow).
String _quoteOfTheDay() {
  final d = DateTime.now();
  return _quotes[(d.year * 366 + d.month * 31 + d.day) % _quotes.length];
}

/// Avatar, name and one muted line (greeting · phone) — the same plain header as the employee profile page.
class _WhoRow extends StatelessWidget {
  const _WhoRow({
    required this.name,
    required this.phone,
    required this.avatar,
    required this.onBreak,
  });
  final String name;
  final String phone;
  final String? avatar;
  final bool onBreak;

  @override
  Widget build(BuildContext context) {
    final g = _greeting(onBreak);
    final sub = [g.text, if (phone.isNotEmpty) phone].join(' · ');
    return Row(
      children: [
        AppAvatar(name: name, imageUrl: avatar, size: 52),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                sub,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, color: context.mutedColor),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A plain bordered card of label / value rows (like the profile's Job card), then the quote of the day.
class _DetailsCard extends StatelessWidget {
  const _DetailsCard({required this.onBreak});
  final bool onBreak;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = theme.dividerColor.withValues(alpha: 0.6);
    Widget row(String k, String v, {Color? color}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Text(k, style: TextStyle(fontSize: 13, color: context.mutedColor)),
          const Spacer(),
          Text(
            v,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          row(
            'Status',
            onBreak ? 'On break' : 'Not clocked in',
            color: onBreak ? const Color(0xFFB45309) : const Color(0xFFB91C1C),
          ),
          Divider(height: 1, color: line),
          const SizedBox(height: 12),
          Text(
            _quoteOfTheDay(),
            style: TextStyle(
              color: context.mutedColor,
              fontSize: 12.5,
              height: 1.45,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}

/// Fades and slides a block up once when the page opens; [delay] (ms) staggers one block after another.
class _Enter extends StatelessWidget {
  const _Enter({required this.child, this.delay = 0});
  final Widget child;
  final int delay;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 450 + delay),
      curve: Interval(delay / (450 + delay), 1, curve: Curves.easeOutCubic),
      builder:
          (_, t, c) => Opacity(
            opacity: t,
            child: Transform.translate(
              offset: Offset(0, 18 * (1 - t)),
              child: c,
            ),
          ),
      child: child,
    );
  }
}
