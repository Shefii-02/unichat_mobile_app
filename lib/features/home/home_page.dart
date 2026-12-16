import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unichat_mobile_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:unichat_mobile_app/features/home/home_hero_header.dart';
import 'package:unichat_mobile_app/features/modules/module_providers.dart';
import 'package:unichat_mobile_app/features/sticky/sticky_overlay.dart';
import 'package:unichat_mobile_app/features/workspace/workspace_provider.dart';
import 'package:unichat_mobile_app/features/workspace_home/company_admin_body.dart';
import 'package:unichat_mobile_app/features/workspace_home/sales_body.dart';
import 'package:unichat_mobile_app/features/workspace_home/workspace_home.dart';

/// Home frame shared by every dashboard: hero header (with the workspace dropdown), then the page of the active workspace —
/// Company Admin, Sales, HR, Marketing, Accounts or Administrators — each in its own file under `workspace_home/`.
/// Sticky notes / to-do floating buttons live here (toggle in Settings).
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  /// Bumped on every pull-down; keys the body so widgets that fetch in their own state (feeds, clock strip, team panel) reload too.
  int _tick = 0;

  Future<void> _refresh() async {
    ref.invalidate(authProvider);
    ref.invalidate(analyticsOverviewProvider);
    ref.invalidate(wsHomeProvider);
    ref.invalidate(wsAccountsProvider);
    ref.invalidate(wsReceivableProvider);
    ref.invalidate(hrAttendanceMeProvider);
    ref.invalidate(dashboardMeProvider);
    ref.invalidate(attendanceCalendarProvider);
    ref.invalidate(attendanceHistoryProvider);
    ref.invalidate(homeDashProvider);
    ref.invalidate(crmMyTasksProvider);
    if (mounted) setState(() => _tick++);
    // hold the spinner until the main sources have really re-fetched
    await Future.wait([
      ref.read(hrAttendanceMeProvider.future),
      ref.read(dashboardMeProvider.future),
    ].map((f) => f.then<void>((_) {}, onError: (_) {})));
  }

  @override
  Widget build(BuildContext context) {
    final page = KeyedSubtree(
      key: ValueKey(_tick),
      child:
          workspaceBodyFor(ref.watch(activeWorkspaceProvider)) ??
          const CompanyAdminBody(),
    );
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: StickyOverlay(
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.only(bottom: 32),
              children: [const HomeHeroHeader(), page],
            ),
          ),
        ),
      ),
    );
  }
}
