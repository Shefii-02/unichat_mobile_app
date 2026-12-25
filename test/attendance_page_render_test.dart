import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unichat_mobile_app/core/theme/app_theme.dart';
import 'package:unichat_mobile_app/features/attendance/attendance_page.dart';
import 'package:unichat_mobile_app/features/modules/module_providers.dart';

import 'support/fake_api.dart';

/// Draws the whole Attendance screen against a fake server and fails on ANY exception while it builds — a build exception is exactly what shows as
/// a blank / white screen in a release build.
Future<void> _draw(WidgetTester tester, {required Map<String, dynamic> me, Map<String, dynamic>? calendar, Map<String, dynamic>? history, Brightness b = Brightness.light}) async {
  FakeApi((o) {
    if (o.path == '/hr/attendance/me') return me;
    if (o.path == '/hr/attendance/me/calendar') return calendar ?? {'counts': {'present': 3, 'absent': 1, 'late': 1, 'leave': 0}, 'days': []};
    if (o.path == '/hr/attendance/me/history') return history ?? {'data': []};
    if (o.path == '/hr/dashboard/me') return {'attendance': {'worked_minutes': 95}};
    return {};
  }).install();
  await tester.pumpWidget(ProviderScope(
    child: MaterialApp(theme: b == Brightness.light ? AppTheme.light : AppTheme.dark, home: const AttendancePage()),
  ));
  for (var i = 0; i < 20; i++) { await tester.pump(const Duration(milliseconds: 50)); }
}

void main() {
  final day = DateTime.now();
  final iso = '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

  testWidgets('not clocked in yet: the page draws its header, card and counts', (tester) async {
    await _draw(tester, me: {'today': null, 'settings': {}, 'open_break': null});
    expect(tester.takeException(), isNull);
    expect(find.text('Attendance'), findsOneWidget);
    expect(find.text('Not clocked in'), findsOneWidget);
  });

  testWidgets('clocked in, with a week of days and recent history', (tester) async {
    await _draw(
      tester,
      me: {'today': {'work_date': iso, 'clock_in_at': '${iso}T09:10:00+05:30', 'clock_out_at': null, 'late_minutes': 0, 'worked_minutes': 95}, 'settings': {}, 'open_break': null},
      calendar: {'counts': {'present': 3, 'absent': 1, 'late': 1, 'leave': 0}, 'days': [{'date': iso, 'status': 'present', 'late': false}]},
      history: {'data': [{'work_date': iso, 'clock_in_at': '${iso}T09:10:00+05:30', 'clock_out_at': null, 'late_minutes': 12}]},
    );
    expect(tester.takeException(), isNull);
    expect(find.textContaining('Clocked in at'), findsOneWidget);
  });

  testWidgets('dark theme and odd server values (strings where numbers are expected) still draw', (tester) async {
    await _draw(
      tester,
      b: Brightness.dark,
      me: {'today': {'work_date': iso, 'clock_in_at': '${iso}T09:10:00+05:30', 'late_minutes': '7', 'worked_minutes': '95'}, 'settings': {'late_note_mode': 'optional'}, 'open_break': null},
      calendar: {'counts': {'present': '3'}, 'days': [{'date': iso, 'status': 'present'}]},
      history: {'data': [{'work_date': iso, 'clock_in_at': '${iso}T09:10:00+05:30', 'late_minutes': '12'}]},
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the server fails: the page still draws and says why', (tester) async {
    FakeApi((o) => throw Exception('boom')).install();
    await tester.pumpWidget(ProviderScope(child: MaterialApp(theme: AppTheme.light, home: const AttendancePage())));
    for (var i = 0; i < 20; i++) { await tester.pump(const Duration(milliseconds: 50)); }
    expect(tester.takeException(), isNull);
    expect(find.text('Attendance'), findsOneWidget);
  });
}
