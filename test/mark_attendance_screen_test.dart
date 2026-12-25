import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:unichat_mobile_app/core/theme/app_theme.dart';
import 'package:unichat_mobile_app/features/attendance/selfie_capture_page.dart';

void main() {
  setUp(() {
    for (final name in ['flutter.baseflow.com/geolocator', 'flutter.baseflow.com/geolocator_android', 'flutter.baseflow.com/geolocator_apple']) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        MethodChannel(name),
        (call) async => call.method == 'isLocationServiceEnabled' ? false : null,
      );
    }
  });

  testWidgets('the camera screen shows the live time (h:mm:ss am/pm) and says so when the location cannot be read', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: Builder(builder: (c) => Scaffold(body: ElevatedButton(onPressed: () => showDialog(context: c, builder: (_) => const SelfieCapturePage()), child: const Text('Open')))),
    ));
    await tester.tap(find.text('Open'));
    await tester.pump(const Duration(milliseconds: 100));

    final t = tester.widget<Text>(find.byKey(const ValueKey('camera-time'))).data!;
    expect(RegExp(r'^\d{1,2}:\d{2}:\d{2} (AM|PM)$').hasMatch(t), isTrue, reason: 'got "$t"');
    expect(find.text(DateFormat('EEEE, d MMMM yyyy').format(DateTime.now())), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Location not available'), findsOneWidget, reason: 'no GPS in a test: a clear message and a Retry, not a spinner forever');
    expect(find.text('Retry'), findsOneWidget);

    await tester.pump(const Duration(seconds: 13));   // the camera's own open-timeout runs out
    Navigator.of(tester.element(find.byType(SelfieCapturePage))).pop();   // stops the clock timer
    await tester.pump();
  });
}
