import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unichat_mobile_app/core/network/connectivity_service.dart';
import 'package:unichat_mobile_app/core/storage/local_storage.dart';
import 'package:unichat_mobile_app/core/widgets/connection_gate.dart';
import 'package:unichat_mobile_app/core/theme/app_theme.dart';
import 'package:unichat_mobile_app/features/app_lock/app_lock_provider.dart';
import 'package:unichat_mobile_app/features/profile/profile_page.dart';
import 'package:unichat_mobile_app/features/settings/presentation/pages/settings_page.dart';

import 'support/fake_api.dart';

/// Smoke tests with the accessibility (semantics) tree ON. In debug builds Flutter then checks, after every frame, that no render object has stale
/// parent data ("!semantics.parentDataDirty"); these open Settings and Profile, flip what they react to, and put the connection overlay over Settings.
/// They pass today: the assertion seen on a phone has not been reproduced here (see the notes in settings_page.dart).
Future<void> _pump(WidgetTester tester, [int steps = 20]) async {
  for (var i = 0; i < steps; i++) { await tester.pump(const Duration(milliseconds: 40)); }
}

void main() {
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/local_auth'),
      (call) async => switch (call.method) { 'getAvailableBiometrics' => <String>[], _ => false },
    );
  });

  testWidgets('Settings with the accessibility tree on survives the app-lock state flipping', (tester) async {
    final handle = tester.ensureSemantics();
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    await LocalStorage.init();
    FakeApi((o) => {})..install();
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: MaterialApp(theme: AppTheme.light, home: const SettingsPage())));
    await _pump(tester);
    expect(tester.takeException(), isNull, reason: 'first build');

    final n = container.read(appLockProvider.notifier);
    for (var i = 0; i < 3; i++) {
      await n.refresh();      // the async result that flips several sibling tiles in one frame
      await _pump(tester, 5);
      expect(tester.takeException(), isNull, reason: 'refresh #$i');
    }
    handle.dispose();
  });

  gateTests();
  profileTests();
}

// ── the connection layer that wraps the whole app ──
class _Ctl extends ConnectivityController {
  @override
  ConnState build() => const ConnState();
  void put(ConnState s) => state = s;
}

void gateTests() {
  testWidgets('the no-internet / server-down page and the "Back online" bar come and go over Settings without breaking the layout (semantics on)', (tester) async {
    final handle = tester.ensureSemantics();
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    await LocalStorage.init();
    FakeApi((o) => {})..install();
    final ctl = _Ctl();
    final container = ProviderContainer(overrides: [connectivityProvider.overrideWith(() => ctl)]);
    addTearDown(container.dispose);

    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(theme: AppTheme.light, builder: (c, child) => ConnectionGate(child: child ?? const SizedBox.shrink()), home: const SettingsPage()),
    ));
    await _pump(tester);
    expect(tester.takeException(), isNull, reason: 'first build');

    for (final s in [
      const ConnState(status: ConnStatus.noNetwork, retryIn: 3),
      const ConnState(status: ConnStatus.noNetwork, retryIn: 2, checking: true),
      const ConnState(status: ConnStatus.serverDown, retryIn: 5),
      const ConnState(restored: 1, justRestored: true),
      const ConnState(restored: 1),
      const ConnState(status: ConnStatus.serverDown, retryIn: 5, restored: 1),
      const ConnState(restored: 2, justRestored: true),
      const ConnState(restored: 2),
    ]) {
      ctl.put(s);
      await _pump(tester, 4);
      expect(tester.takeException(), isNull, reason: '${s.status} justRestored=${s.justRestored}');
    }
    handle.dispose();
  });
}

void profileTests() {
  testWidgets('Profile with the accessibility tree on: builds and scrolls without a layout error', (tester) async {
    final handle = tester.ensureSemantics();
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    await LocalStorage.init();
    FakeApi((o) => {})..install();
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: MaterialApp(theme: AppTheme.light, home: const ProfilePage())));
    await _pump(tester);
    expect(tester.takeException(), isNull, reason: 'first build');
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
    await _pump(tester, 6);
    expect(tester.takeException(), isNull, reason: 'after scroll');
    handle.dispose();
  });
}
