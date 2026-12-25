import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unichat_mobile_app/core/storage/local_storage.dart';
import 'package:unichat_mobile_app/core/theme/app_theme.dart';
import 'package:unichat_mobile_app/features/attendance/attendance_gate.dart';
import 'package:unichat_mobile_app/features/attendance/clock_in_required_page.dart';

import 'support/fake_api.dart';

class _Gate extends AttendanceGateNotifier {
  @override
  AttendanceGateState build() => const AttendanceGateState(loaded: true, needsClockIn: true);
}

Future<void> _open(WidgetTester tester, {required bool reduceMotion}) async {
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  FlutterSecureStorage.setMockInitialValues({});
  SharedPreferences.setMockInitialValues({});
  await LocalStorage.init();
  FakeApi((o) => {}).install();
  final router = GoRouter(routes: [GoRoute(path: '/', builder: (_, __) => const ClockInRequiredPage())]);
  await tester.pumpWidget(ProviderScope(
    overrides: [attendanceGateProvider.overrideWith(_Gate.new)],
    child: MaterialApp.router(
      theme: AppTheme.light,
      routerConfig: router,
      builder: (c, child) => MediaQuery(data: MediaQuery.of(c).copyWith(disableAnimations: reduceMotion), child: child!),
    ),
  ));
}

void main() {
  testWidgets('the minimal clock-in page fades in, lays out, and its live clock shows h:mm:ss am/pm', (tester) async {
    await _open(tester, reduceMotion: false);
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull, reason: 'frame $i');
    }
    expect(find.text('Start your day'), findsOneWidget);
    expect(find.byKey(const ValueKey('live-clock')), findsOneWidget);
    expect(find.text('Not clocked in'), findsOneWidget);
    expect(find.textContaining('Good '), findsOneWidget, reason: 'greeting is the muted line under the name');
    final shown = tester.widget<Text>(find.byKey(const ValueKey('live-clock'))).data!;
    expect(RegExp(r'^\d{1,2}:\d{2}:\d{2} (AM|PM)$').hasMatch(shown), isTrue, reason: 'got "$shown"');
    await tester.pumpWidget(const SizedBox());   // stops the repeating animations and the clock
  });

  testWidgets('with "reduce motion" on the page shows at once', (tester) async {
    await _open(tester, reduceMotion: true);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    expect(find.text('Start your day'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
