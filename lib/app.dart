import 'package:flutter/material.dart';
import 'package:unichat_mobile_app/services/push_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:overlay_support/overlay_support.dart';
import 'package:unichat_mobile_app/core/network/connectivity_service.dart';
import 'package:unichat_mobile_app/core/network/dio_client.dart';
import 'package:unichat_mobile_app/core/widgets/connection_gate.dart';
import 'package:unichat_mobile_app/features/workspace_home/ws_style.dart' show wsHomeProvider;
import 'package:unichat_mobile_app/core/router/app_router.dart';
import 'package:unichat_mobile_app/core/services/heartbeat_service.dart';
import 'package:unichat_mobile_app/core/theme/app_theme.dart';
import 'package:unichat_mobile_app/core/theme/theme_provider.dart';
import 'package:unichat_mobile_app/features/auth/presentation/providers/auth_provider.dart';

class FlowexaApp extends ConsumerStatefulWidget {
  const FlowexaApp({super.key});

  @override
  ConsumerState<FlowexaApp> createState() => _FlowexaAppState();
}

class _FlowexaAppState extends ConsumerState<FlowexaApp> with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && ref.read(authProvider).value != null) PushService.instance.resync();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ref.read(heartbeatServiceProvider).start();
    // See DioClient.onAuthFailure's doc comment — this is what actually gets the user
    // bounced to device re-login (QR/PIN) the moment a request proves their token is dead,
    // instead of them being stuck on a broken screen until they restart the app.
    DioClient.onAuthFailure =
        () => ref.read(authProvider.notifier).forceSignOut();
    DioClient.onConnectionProblem = () => ref.read(connectivityProvider.notifier).reportFailure();   // a request that could not connect: check right away
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authProvider, (prev, next) {
      final was = prev?.value != null;
      final now = next.value != null;
      if (now && !was) PushService.instance.register();
    });
    // the connection came back: reload what was loading when it dropped (the Home; other screens reload on pull-down or when opened)
    ref.listen(connectivityProvider.select((c) => c.restored), (prev, next) {
      if (next > (prev ?? 0)) ref.invalidate(wsHomeProvider('sales'));
    });
    final router = ref.watch(routerProvider);
    final mode = ref.watch(themeModeProvider);

    return OverlaySupport.global(
      child: MaterialApp.router(
        title: 'Teamzo',
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: mode,
        routerConfig: router,
        scrollBehavior: const _AlwaysScrollBehavior(),
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en'), Locale('ml'), Locale('hi')],
        debugShowCheckedModeBanner: false,
        builder: (context, child) => ConnectionGate(child: child ?? const SizedBox.shrink()),   // "no internet" / "server down" landing pages over the whole app
      ),
    );
  }
}

/// Makes every scrollable overscroll-able even when its content is shorter than the
/// screen, so pull-to-refresh works on short lists too.
class _AlwaysScrollBehavior extends MaterialScrollBehavior {
  const _AlwaysScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const AlwaysScrollableScrollPhysics().applyTo(
        super.getScrollPhysics(context),
      );
}
