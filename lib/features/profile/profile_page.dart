import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:unichat_mobile_app/core/nav/mobile_config_provider.dart';
import 'package:unichat_mobile_app/core/theme/mockup_palette.dart';
import 'package:unichat_mobile_app/core/constants/api_constants.dart';
import 'package:unichat_mobile_app/features/app_lock/app_lock_actions.dart';
import 'package:unichat_mobile_app/features/app_lock/app_lock_provider.dart';
import 'package:unichat_mobile_app/features/auth/data/models/user_model.dart';
import 'package:unichat_mobile_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:unichat_mobile_app/features/modules/_shared.dart';
import 'package:unichat_mobile_app/features/modules/module_providers.dart';

/// Profile screen: avatar/name/role, a few at-a-glance stats (this month's sales, team
/// rank, day streak — all real, drawn from the same aggregates the Home/Target screens
/// use), and menu groups for account/preferences, including logout.
class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final user = ref.watch(authProvider).value;
    final dash = ref
        .watch(dashboardMeProvider)
        .maybeWhen(orElse: () => null, data: (d) => d);
    final sales = ref
        .watch(salesMeProvider(null))
        .maybeWhen(orElse: () => null, data: (d) => d);

    final cfg = ref
        .watch(mobileConfigProvider)
        .maybeWhen(data: (c) => c, orElse: () => const MobileConfig());

    final name = user?.name ?? '';
    final initials =
        name.trim().isEmpty
            ? '?'
            : name
                .trim()
                .split(' ')
                .where((w) => w.isNotEmpty)
                .map((w) => w[0].toUpperCase())
                .take(2)
                .join();
    final rank = (dash?['rank'] is Map) ? (dash!['rank'] as Map) : const {};
    final streak =
        (dash?['streak'] is Map) ? (dash!['streak'] as Map) : const {};

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(authProvider);
            ref.invalidate(dashboardMeProvider);
            ref.invalidate(salesMeProvider);
          },
          child: ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              _ProfileHeader(user: user, initials: initials),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: _StatTile(
                        value:
                            sales?['achieved'] != null
                                ? '₹${compact(sales!['achieved'])}'
                                : '—',
                        label: 'This month',
                        tint: tintGreen,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StatTile(
                        value:
                            rank['position'] != null
                                ? '#${rank['position']}'
                                : '—',
                        label: 'Team rank',
                        tint: tintAmber,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StatTile(
                        value: '${streak['days'] ?? 0}',
                        label: 'Day streak',
                        tint: tintLavender,
                      ),
                    ),
                  ],
                ),
              ),
              _MenuGroup(
                label: 'Account',
                items: [
                  if (cfg.profileItem('personal'))
                    _MenuItem(
                      Icons.person_outline_rounded,
                      'Personal details',
                      onTap: () => context.push('/edit-profile'),
                    ),
                  if (cfg.profileItem('documents'))
                    _MenuItem(
                      Icons.folder_outlined,
                      'Documents',
                      onTap: () => context.push('/documents'),
                    ),
                  if (cfg.profileItem('leave'))
                    _MenuItem(
                      Icons.event_available_outlined,
                      'Leave',
                      onTap: () => context.push('/my-leave'),
                    ),
                  if (cfg.profileItem('devices'))
                    _MenuItem(
                      Icons.devices_rounded,
                      'Linked devices',
                      onTap: () => context.push('/devices'),
                    ),
                ],
              ),
              _MenuGroup(
                label: 'Preferences',
                items: [
                  if (cfg.profileItem('display'))
                    _MenuItem(
                      Icons.palette_outlined,
                      'Display',
                      onTap: () => context.push('/display'),
                    ),
                  if (cfg.profileItem('settings'))
                    _MenuItem(
                      Icons.settings_outlined,
                      'Settings',
                      onTap: () => context.push('/settings'),
                    ),
                  if (cfg.profileItem('notifications'))
                    _MenuItem(
                      Icons.notifications_none_rounded,
                      'Notifications',
                      onTap: () => context.push('/notifications'),
                    ),
                  if (cfg.profileItem('help'))
                    _MenuItem(
                      Icons.headset_mic_outlined,
                      'Help and support',
                      onTap: () => context.push('/help'),
                    ),
                  _MenuItem(
                    Icons.logout_rounded,
                    'Log out',
                    danger: true,
                    onTap:
                        () => ref
                            .read(authProvider.notifier)
                            .logout(clearAppLock: true),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  static String _titleCase(String s) =>
      s.isEmpty
          ? s
          : s
              .split('_')
              .map(
                (w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}',
              )
              .join(' ');
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.value,
    required this.label,
    required this.tint,
  });
  final String value;
  final String label;
  final Tint tint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        color: tint.$1,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: tint.$2,
            ),
          ),
          Text(label, style: TextStyle(fontSize: 9, color: tint.$3)),
        ],
      ),
    );
  }
}

class _MenuItem {
  const _MenuItem(
    this.icon,
    this.label, {
    required this.onTap,
    this.danger = false,
    this.trailing,
    this.keyName,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  /// Replaces the chevron (e.g. an on/off switch).
  final Widget? trailing;
  final String? keyName;
}

class _MenuGroup extends StatelessWidget {
  const _MenuGroup({required this.label, required this.items});
  final String label;
  final List<_MenuItem> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 6),
            child: Text(
              label,
              style: TextStyle(fontSize: 11, color: context.mutedColor),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: context.altSurface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                for (int i = 0; i < items.length; i++)
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: items[i].onTap,
                      borderRadius: BorderRadius.vertical(
                        top: i == 0 ? const Radius.circular(12) : Radius.zero,
                        bottom:
                            i == items.length - 1
                                ? const Radius.circular(12)
                                : Radius.zero,
                      ),
                      child: Container(
                        key:
                            items[i].keyName != null
                                ? ValueKey(items[i].keyName)
                                : null,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 13,
                        ),
                        decoration: BoxDecoration(
                          border:
                              i < items.length - 1
                                  ? Border(
                                    bottom: BorderSide(
                                      color: context.lineColor,
                                    ),
                                  )
                                  : null,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              items[i].icon,
                              size: 18,
                              color:
                                  items[i].danger
                                      ? M.redMuted
                                      : context.mutedColor,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                items[i].label,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: items[i].danger ? M.redMuted : null,
                                ),
                              ),
                            ),
                            if (items[i].trailing != null)
                              items[i].trailing!
                            else if (!items[i].danger)
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 18,
                                color: context.mutedColor,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The top of the Profile: who this is, at a glance. A ringed avatar (tap = edit profile), the full name, the role and company, then a
/// clean card with the mobile number and the email (tap a row to copy it).
class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.user, required this.initials});
  final UserModel? user;
  final String initials;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final avatarUrl = resolveStorageUrl(user?.avatar);
    final name = (user?.name ?? '').trim();
    final role = ProfilePage._titleCase(user?.role ?? '');
    final company = (user?.companyName ?? '').trim();
    final phone = (user?.phone ?? '').trim();
    final email = (user?.email ?? '').trim();

    return Column(children: [
      // ── hero: avatar, name, role, company ──
      Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 26),
        decoration: const BoxDecoration(
          color: M.heroBg,
          // borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
        ),
        child: Column(children: [
          GestureDetector(
            onTap: () => context.push('/edit-profile'),
            child: Stack(clipBehavior: Clip.none, children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.9),
                  boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 14, offset: Offset(0, 6))],
                ),
                child: CircleAvatar(
                  radius: 42,
                  backgroundColor: M.heroAvatarBg,
                  backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
                  child: avatarUrl == null ? Text(initials, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 26, color: M.heroAvatarText)) : null,
                ),
              ),
              Positioned(
                right: -2,
                bottom: 0,
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(color: M.heroRing, shape: BoxShape.circle, border: Border.all(color: M.heroBg, width: 2.5)),
                  child: const Icon(Icons.edit_rounded, size: 14, color: Colors.white),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 14),
          Text(
            name.isEmpty ? 'Your name' : name,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: Colors.white, height: 1.2),
          ),
          const SizedBox(height: 8),
          Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 6, children: [
            if (role.isNotEmpty)
              _HeroChip(icon: Icons.verified_user_outlined, label: role, strong: true),
            if (company.isNotEmpty) _HeroChip(icon: Icons.business_rounded, label: company),
          ]),
        ]),
      ),
      // ── contact card ──
      Container(
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.dividerColor.withValues(alpha: 0.5)),
        ),
        child: Column(children: [
          _ContactRow(icon: Icons.phone_iphone_rounded, tint: const Color(0xFF16A34A), label: 'Mobile', value: phone),
          Divider(height: 1, indent: 62, color: theme.dividerColor.withValues(alpha: 0.5)),
          _ContactRow(icon: Icons.mail_outline_rounded, tint: const Color(0xFF2563EB), label: 'Email', value: email),
        ]),
      ),
    ]);
  }
}

class _HeroChip extends StatelessWidget {
  const _HeroChip({required this.icon, required this.label, this.strong = false});
  final IconData icon;
  final String label;
  final bool strong;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(
          color: strong ? M.heroRing.withValues(alpha: 0.9) : Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 5),
          Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white))),
        ]),
      );
}

/// One line of the contact card: a tinted icon, a small label, the value. Tap to copy; "Not added" when empty.
class _ContactRow extends StatelessWidget {
  const _ContactRow({required this.icon, required this.tint, required this.label, required this.value});
  final IconData icon;
  final Color tint;
  final String label, value;

  @override
  Widget build(BuildContext context) {
    final has = value.isNotEmpty;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: !has
          ? null
          : () {
              Clipboard.setData(ClipboardData(text: value));
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text('$label copied'), duration: const Duration(seconds: 1)));
            },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: tint.withValues(alpha: 0.12), shape: BoxShape.circle),
            child: Icon(icon, size: 19, color: tint),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: context.mutedColor)),
              const SizedBox(height: 1),
              Text(has ? value : 'Not added', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: has ? null : context.mutedColor)),
            ]),
          ),
          if (has) Icon(Icons.copy_rounded, size: 17, color: context.mutedColor),
        ]),
      ),
    );
  }
}
