import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unichat_mobile_app/core/network/connectivity_service.dart';
import 'package:unichat_mobile_app/core/storage/local_storage.dart';
import 'package:unichat_mobile_app/core/widgets/connection_gate.dart';
import 'package:unichat_mobile_app/core/theme/app_theme.dart';
import 'package:unichat_mobile_app/features/modules/module_providers.dart';
import 'package:unichat_mobile_app/features/profile/profile_page.dart';
import 'package:unichat_mobile_app/features/settings/presentation/pages/settings_page.dart';

import 'support/fake_api.dart';

Future<void> _pump(WidgetTester tester, [int steps = 20]) async {
  for (var i = 0; i < steps; i++) { await tester.pump(const Duration(milliseconds: 50)); }
}

class _Ctl extends ConnectivityController {
  @override
  ConnState build() => const ConnState();
  void put(ConnState s) => state = s;
}

void main() {
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/local_auth'),
      (call) async => switch (call.method) { 'getAvailableBiometrics' => <String>[], _ => false },
    );
  });

  testWidgets('Profile -> Settings -> back, with the accessibility tree on', (tester) async {
    final handle = tester.ensureSemantics();
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    await LocalStorage.init();
    FakeApi((o) => {})..install();
    final router = GoRouter(initialLocation: '/profile', routes: [
      GoRoute(path: '/profile', builder: (_, __) => const ProfilePage()),
      GoRoute(path: '/settings', builder: (_, __) => const SettingsPage()),
    ]);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: MaterialApp.router(theme: AppTheme.light, routerConfig: router)));
    await _pump(tester);
    expect(tester.takeException(), isNull, reason: 'profile first build');

    router.push('/settings');                 // what the Settings row does
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      final e = tester.takeException();
      expect(e, isNull, reason: 'while opening Settings, frame $i');
    }
    await _pump(tester, 40);
    expect(tester.takeException(), isNull, reason: 'settled on Settings');

    router.pop();
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull, reason: 'while going back, frame $i');
    }
    handle.dispose();
  });

  testWidgets('Profile -> Settings -> back under the app-wide connection layer, with the connection state changing meanwhile', (tester) async {
    final handle = tester.ensureSemantics();
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    await LocalStorage.init();
    FakeApi((o) => {})..install();
    final router = GoRouter(initialLocation: '/profile', routes: [
      GoRoute(path: '/profile', builder: (_, __) => const ProfilePage()),
      GoRoute(path: '/settings', builder: (_, __) => const SettingsPage()),
    ]);
    final ctl = _Ctl();
    final container = ProviderContainer(overrides: [connectivityProvider.overrideWith(() => ctl)]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router, builder: (c, child) => ConnectionGate(child: child ?? const SizedBox.shrink())),
    ));
    await _pump(tester);
    expect(tester.takeException(), isNull, reason: 'profile first build');
    router.push('/settings');
    for (var i = 0; i < 20; i++) {
      if (i == 5) ctl.put(const ConnState(status: ConnStatus.serverDown, retryIn: 3));
      if (i == 12) ctl.put(const ConnState(restored: 1, justRestored: true));
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull, reason: 'opening Settings, frame $i');
    }
    await _pump(tester, 40);
    expect(tester.takeException(), isNull, reason: 'settled');
    router.pop();
    await _pump(tester, 30);
    expect(tester.takeException(), isNull, reason: 'back on Profile');
    handle.dispose();
  });

  testWidgets('Settings while the notification preferences fail to load and then load (the error line appears and goes), semantics on', (tester) async {
    final handle = tester.ensureSemantics();
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    await LocalStorage.init();
    var calls = 0;
    FakeApi((o) {
      if (o.path.contains('notification-preferences')) {
        calls++;
        return calls == 1 ? const FakeReply(500, {'message': 'Server error'}) : {'data': {'new_lead': true, 'followup_due': true}};
      }
      return {};
    }).install();
    final router = GoRouter(initialLocation: '/profile', routes: [
      GoRoute(path: '/profile', builder: (_, __) => const ProfilePage()),
      GoRoute(path: '/settings', builder: (_, __) => const SettingsPage()),
    ]);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: MaterialApp.router(theme: AppTheme.light, routerConfig: router)));
    await _pump(tester);
    router.push('/settings');
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull, reason: 'frame $i');
    }
    container.invalidate(notificationPreferencesProvider);   // a retry: error -> data
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull, reason: 'after retry, frame $i');
    }
    handle.dispose();
  });

  testWidgets('Settings with real notification data: modes picked, two devices (one expanded), semantics on', (tester) async {
    final handle = tester.ensureSemantics();
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    await LocalStorage.init();
    FakeApi((o) {
      if (o.path.endsWith('/notification-preferences/me')) return {'data': {'new_lead': true, 'followup_due': true, 'modes': {'leads': 'sound', 'tasks': 'silent'}}};
      if (o.path.endsWith('/notification-preferences/devices')) {
        return {'data': [
          {'id': 1, 'type': 'android', 'name': 'Pixel 8', 'current': true, 'modes': {'leads': 'sound'}},
          {'id': 2, 'type': 'web', 'name': 'Chrome', 'current': false, 'modes': {}},
        ]};
      }
      return {};
    }).install();
    final router = GoRouter(initialLocation: '/profile', routes: [
      GoRoute(path: '/profile', builder: (_, __) => const ProfilePage()),
      GoRoute(path: '/settings', builder: (_, __) => const SettingsPage()),
    ]);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: MaterialApp.router(theme: AppTheme.light, routerConfig: router)));
    await _pump(tester);
    router.push('/settings');
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      final e = tester.takeException();
      expect(e, isNull, reason: 'frame $i');
    }
    // open and close the second (collapsed) device
    final second = find.text('Chrome');
    if (second.evaluate().isNotEmpty) {
      await tester.tap(second);
      await _pump(tester, 15);
      expect(tester.takeException(), isNull, reason: 'expanding a device');
      await tester.tap(second);
      await _pump(tester, 15);
      expect(tester.takeException(), isNull, reason: 'collapsing a device');
    }
    handle.dispose();
  });
}
