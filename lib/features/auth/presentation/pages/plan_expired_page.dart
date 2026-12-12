import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unichat_mobile_app/core/theme/app_theme.dart';
import 'package:unichat_mobile_app/features/auth/presentation/providers/auth_provider.dart';

/// Shown instead of the whole app once the company's plan / trial has ended.
/// Deliberately has no purchase button — plans are bought on the website.
class PlanExpiredPage extends ConsumerStatefulWidget {
  const PlanExpiredPage({super.key});
  @override
  ConsumerState<PlanExpiredPage> createState() => _PlanExpiredPageState();
}

class _PlanExpiredPageState extends ConsumerState<PlanExpiredPage> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Information only — when the person comes back to the app (e.g. after the admin renewed on the website) the account is re-read
  /// and the router lets them in by itself if the plan is active again.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) ref.read(authProvider.notifier).refreshSelf();
  }

  String _date(String? iso) {
    final d = iso == null ? null : DateTime.tryParse(iso)?.toLocal();
    if (d == null) return '';
    const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${d.day} ${m[d.month - 1]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).value;
    final plan = user?.planName;
    final ended = _date(user?.planEndedAt);
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Container(
                color: Colors.white,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(colors: [Color(0xFFFBBF24), Color(0xFFFB923C), Color(0xFFFB7185)]),
                    ),
                    child: Column(children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(20)),
                        child: const Text('PLAN EXPIRED', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1)),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        width: 76, height: 76,
                        decoration: const BoxDecoration(color: Colors.white24, shape: BoxShape.circle),
                        alignment: Alignment.center,
                        child: const Text('⏰', style: TextStyle(fontSize: 42)),
                      ),
                      const SizedBox(height: 14),
                      Text(plan != null ? 'Your $plan plan has ended' : 'Your plan has ended',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: Colors.white)),
                      const SizedBox(height: 6),
                      const Text('Renew now to keep using Teamzo. Your data is safe.',
                          textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: Colors.white)),
                    ]),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      if (user?.companyName != null || ended.isNotEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppPalette.ground,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(children: [
                            if (user?.companyName != null) _row('Company', user!.companyName!),
                            if (plan != null) _row('Plan', plan),
                            if (ended.isNotEmpty) _row('Ended on', ended),
                          ]),
                        ),
                      const SizedBox(height: 14),
                      const Text(
                        'Your leads, chats, contacts and files are safe — nothing is deleted. Please ask your company admin to renew or upgrade the plan on the Teamzo website. Access returns as soon as it is renewed.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: AppPalette.muted, height: 1.4),
                      ),
                      const SizedBox(height: 18),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => launchUrl(Uri.parse('mailto:support@teamzo.io?subject=Plan%20expired')),
                          icon: const Icon(Icons.headset_mic_outlined, size: 18),
                          label: const Text('Contact support'),
                        ),
                      ),
                      TextButton(
                        onPressed: () => ref.read(authProvider.notifier).logout(),
                        child: const Text('Log out'),
                      ),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(k, style: const TextStyle(fontSize: 13, color: AppPalette.muted)),
          Flexible(child: Text(v, textAlign: TextAlign.end, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppPalette.ink))),
        ]),
      );
}
