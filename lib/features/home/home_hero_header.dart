import 'package:flutter/material.dart';
import 'package:unichat_mobile_app/features/notifications/notification_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:unichat_mobile_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:unichat_mobile_app/features/modules/_shared.dart';
import 'package:unichat_mobile_app/features/modules/module_providers.dart';
import 'package:unichat_mobile_app/core/theme/mockup_palette.dart';
import 'package:unichat_mobile_app/core/constants/api_constants.dart';
import 'package:unichat_mobile_app/features/workspace/workspace_provider.dart';
import 'package:unichat_mobile_app/features/workspace_home/sales_body.dart';

// ══════════════════════════ Hero header (greeting + sales target) ══════════════════════════

class HomeHeroHeader extends ConsumerWidget {
  const HomeHeroHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).value;
    final target = ref
        .watch(dashboardMeProvider)
        .maybeWhen(
          orElse: () => null,
          data:
              (d) =>
                  (d['sales_target'] is Map)
                      ? (d['sales_target'] as Map).cast<String, dynamic>()
                      : null,
        );
    final progress = target?['progress'];
    final pct =
        progress != null ? (num.tryParse('$progress') ?? 0).toDouble() : null;

    final h = DateTime.now().hour;
    final greeting =
        h < 12 ? 'Good morning' : (h < 17 ? 'Good afternoon' : 'Good evening');

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: M.heroBg,
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            color: M.heroBg,
            padding: const EdgeInsets.fromLTRB(20, 10, 18, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 10,
                ),
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => context.push('/settings'),
                      child: CircleAvatar(
                        radius: 20,
                        backgroundColor: M.heroAvatarBg,
                        backgroundImage:
                            resolveStorageUrl(user?.avatar) != null
                                ? NetworkImage(resolveStorageUrl(user!.avatar)!)
                                : null,
                        child:
                            (user?.avatar == null || user!.avatar!.isEmpty)
                                ? Text(
                                  (user?.name.isNotEmpty ?? false)
                                      ? user!.name[0].toUpperCase()
                                      : '?',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: M.heroAvatarText,
                                    fontSize: 13,
                                  ),
                                )
                                : null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            greeting,
                            style: const TextStyle(
                              color: M.heroMuted,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            user?.name ?? '',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const _WorkspaceDropdown(),
                    Consumer(
                      builder:
                          (context, ref, _) => _HeroIconButton(
                            icon: Icons.notifications_none_rounded,
                            showDot:
                                (ref.watch(notificationBadgeProvider).value ??
                                    0) >
                                0, // a dot only when something is really unread
                            onTap:
                                () => context
                                    .push('/notifications')
                                    .then(
                                      (_) => ref.invalidate(
                                        notificationBadgeProvider,
                                      ),
                                    ),
                          ),
                    ),
                    const SizedBox(width: 10),
                    // _HeroIconButton(
                    //   icon: Icons.grid_view_rounded,
                    //   onTap: () => context.push('/quick-actions'),
                    // ),
                  ],
                ),

                // the Sales Home has its own "My target · this month" card right below, so the hero one is hidden there
                if (pct != null &&
                    ref.watch(activeWorkspaceProvider) != 'sales') ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Sales target this month',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: M.heroMuted,
                                ),
                              ),
                              const SizedBox(height: 2),
                              RichText(
                                text: TextSpan(
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: '${pct.toStringAsFixed(0)}% ',
                                    ),
                                    TextSpan(
                                      text: 'of ₹${compact(target?['target'])}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w400,
                                        color: M.heroMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (((num.tryParse('${target?['remaining']}') ??
                                      0)) >
                                  0) ...[
                                const SizedBox(height: 4),
                                Text(
                                  '₹${compact(target?['remaining'])} left · need ₹${compact(target?['need_per_day'])}/day · ${target?['days_left']} days',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 48,
                          height: 48,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              CircularProgressIndicator(
                                value: (pct / 100).clamp(0, 1),
                                strokeWidth: 5,
                                backgroundColor: Colors.white.withValues(
                                  alpha: 0.15,
                                ),
                                valueColor: const AlwaysStoppedAnimation(
                                  M.heroRing,
                                ),
                              ),
                              Text(
                                '${pct.toStringAsFixed(0)}%',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          // SizedBox(height: 15),
        ],
      ),
    );
  }
}

/// Header dropdown (after the greeting + name, before the bell): the workspaces this user is allowed — main section plus sub sections —
/// so one person can view Home as Administrators, Sales, Marketing, HR or Accounts. Hidden when they only have one.
class _WorkspaceDropdown extends ConsumerWidget {
  const _WorkspaceDropdown();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).value;
    final spaces = workspacesFor(user);
    if (spaces.length < 2) return const SizedBox.shrink();
    final activeKey = ref.watch(activeWorkspaceProvider);
    final current = spaces.firstWhere(
      (w) => w.key == activeKey,
      orElse: () => spaces.first,
    );

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: PopupMenuButton<String>(
        tooltip: 'Switch workspace',
        position: PopupMenuPosition.under,
        onSelected: (k) => ref.read(activeWorkspaceProvider.notifier).choose(k),
        itemBuilder:
            (_) => [
              for (final w in spaces)
                PopupMenuItem<String>(
                  value: w.key,
                  child: Row(
                    children: [
                      Icon(
                        w.icon,
                        size: 18,
                        color:
                            w.key == current.key
                                ? Theme.of(context).colorScheme.primary
                                : null,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          w.title,
                          style: TextStyle(
                            fontWeight:
                                w.key == current.key
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                          ),
                        ),
                      ),
                      if (w.key == spaces.first.key)
                        const Text(
                          'Main',
                          style: TextStyle(fontSize: 10, color: Colors.grey),
                        ),
                      if (w.key == current.key)
                        const Padding(
                          padding: EdgeInsets.only(left: 6),
                          child: Icon(Icons.check_rounded, size: 16),
                        ),
                    ],
                  ),
                ),
            ],
        child: Container(
          constraints: const BoxConstraints(maxWidth: 118),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(99),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  current.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 2),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 16,
                color: Colors.white,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroIconButton extends StatelessWidget {
  const _HeroIconButton({
    required this.icon,
    required this.onTap,
    this.showDot = false,
  });
  final IconData icon;
  final VoidCallback onTap;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          shape: BoxShape.circle,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(icon, size: 17, color: Colors.white),
            if (showDot)
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: M.heroDot,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
