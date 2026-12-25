import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unichat_mobile_app/core/network/connectivity_service.dart';

/// Wraps the whole app (MaterialApp.builder). While the phone has no internet, or the server does not answer, a full-screen landing page
/// covers the app: what is wrong, a countdown to the next automatic try, a Try again button, and pull-down to refresh. The moment the
/// connection is back it goes away by itself, shows "Back online" for a few seconds, and the app reloads what failed.
class ConnectionGate extends ConsumerWidget {
  const ConnectionGate({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.watch(connectivityProvider);
    final down = c.status != ConnStatus.online;
    return Stack(
      textDirection: TextDirection.ltr,
      children: [
        child,
        if (down) Positioned.fill(child: ConnectionScreen(state: c, onRetry: () => ref.read(connectivityProvider.notifier).check(manual: true))),
        if (!down && c.justRestored)
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: SafeArea(
              bottom: false,
              child: Material(
                color: const Color(0xFF15803D),
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 7),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.wifi_rounded, color: Colors.white, size: 16),
                    SizedBox(width: 8),
                    Text('Back online', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
                  ]),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The landing page for "no internet" and "server down". Pull down anywhere on it to check again.
class ConnectionScreen extends StatelessWidget {
  const ConnectionScreen({super.key, required this.state, required this.onRetry});
  final ConnState state;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final noNet = state.status == ConnStatus.noNetwork;
    final theme = Theme.of(context);
    final color = noNet ? const Color(0xFFB45309) : const Color(0xFFDC2626);
    return Material(
      color: theme.scaffoldBackgroundColor,
      child: SafeArea(
        child: RefreshIndicator(
          onRefresh: onRetry,
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        width: 104,
                        height: 104,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: color.withValues(alpha: 0.12)),
                        child: Icon(noNet ? Icons.wifi_off_rounded : Icons.cloud_off_rounded, size: 52, color: color),
                      ),
                      const SizedBox(height: 24),
                      Text(noNet ? 'No internet connection' : 'Can\u2019t reach Teamzo', textAlign: TextAlign.center, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 10),
                      Text(
                        noNet
                            ? 'Check your mobile data or Wi\u2011Fi. We\u2019ll reconnect on our own as soon as you\u2019re back online.'
                            : 'Your internet is working, but our server isn\u2019t answering right now. It may be restarting or under maintenance. We\u2019ll keep trying.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14, height: 1.4, color: theme.colorScheme.onSurface.withValues(alpha: 0.65)),
                      ),
                      const SizedBox(height: 26),
                      FilledButton.icon(
                        onPressed: state.checking ? null : onRetry,
                        icon: state.checking ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.refresh_rounded),
                        label: Text(state.checking ? 'Checking\u2026' : 'Try again'),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        state.checking ? 'Checking the connection\u2026' : (state.retryIn > 0 ? 'Trying again in ${state.retryIn}s' : ''),
                        style: TextStyle(fontSize: 12.5, color: theme.colorScheme.onSurface.withValues(alpha: 0.55)),
                      ),
                      const SizedBox(height: 6),
                      Text('Pull down to refresh', style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurface.withValues(alpha: 0.45))),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
