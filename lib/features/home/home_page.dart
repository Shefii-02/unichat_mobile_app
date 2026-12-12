import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unichat_mobile_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:unichat_mobile_app/features/home/home_hero_header.dart';
import 'package:unichat_mobile_app/features/modules/module_providers.dart';
import 'package:unichat_mobile_app/features/sticky/sticky_overlay.dart';
import 'package:unichat_mobile_app/features/workspace/workspace_provider.dart';
import 'package:unichat_mobile_app/features/workspace_home/company_admin_body.dart';
import 'package:unichat_mobile_app/features/workspace_home/workspace_home.dart';

/// Home frame shared by every dashboard: hero header (with the workspace dropdown), then the page of the active workspace —
/// Company Admin, Sales, HR, Marketing, Accounts or Administrators — each in its own file under `workspace_home/`.
/// Sticky notes / to-do floating buttons live here (toggle in Settings).
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = workspaceBodyFor(ref.watch(activeWorkspaceProvider)) ?? const CompanyAdminBody();
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: StickyOverlay(
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(authProvider);
              ref.invalidate(analyticsOverviewProvider);
              ref.invalidate(wsHomeProvider);
              ref.invalidate(wsAccountsProvider);
              ref.invalidate(wsReceivableProvider);
              ref.invalidate(hrAttendanceMeProvider);
              ref.invalidate(dashboardMeProvider);
              ref.invalidate(homeDashProvider);
              ref.invalidate(crmMyTasksProvider);
            },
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
