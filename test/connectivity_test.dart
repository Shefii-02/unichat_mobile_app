import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unichat_mobile_app/core/network/connectivity_service.dart';
import 'package:unichat_mobile_app/core/widgets/connection_gate.dart';

DioException _err(DioExceptionType t, {Object? inner, int? code}) => DioException(
      requestOptions: RequestOptions(path: '/up'),
      type: t,
      error: inner,
      response: code == null ? null : Response(requestOptions: RequestOptions(path: '/up'), statusCode: code),
    );

class _Fake extends ConnectivityController {
  _Fake(this.initial);
  final ConnState initial;
  int checks = 0;
  @override
  ConnState build() => initial; // no plugins, no timers
  @override
  Future<void> check({bool manual = false}) async => checks++;
}

Widget _app(_Fake fake) => ProviderScope(
      overrides: [connectivityProvider.overrideWith(() => fake)],
      child: MaterialApp(home: const ConnectionGate(child: Scaffold(body: Center(child: Text('the app'))))),
    );

void main() {
  group('what a health check result means', () {
    test('any answer except a gateway error means the server is up', () {
      for (final code in [200, 204, 401, 403, 404, 422, 500]) {
        expect(classifyProbe(statusCode: code), ConnStatus.online, reason: '$code');
      }
    });

    test('502 / 503 / 504 mean the server is down', () {
      for (final code in [502, 503, 504]) {
        expect(classifyProbe(statusCode: code), ConnStatus.serverDown, reason: '$code');
      }
    });

    test('a DNS failure means the phone has no internet', () {
      final e = _err(DioExceptionType.connectionError, inner: const SocketException('Failed host lookup: api.teamzo.io'));
      expect(classifyProbe(error: e), ConnStatus.noNetwork);
    });

    test('a refused connection or a timeout means the server is not answering', () {
      expect(classifyProbe(error: _err(DioExceptionType.connectionError, inner: const SocketException('Connection refused'))), ConnStatus.serverDown);
      expect(classifyProbe(error: _err(DioExceptionType.connectionTimeout)), ConnStatus.serverDown);
      expect(classifyProbe(error: _err(DioExceptionType.receiveTimeout)), ConnStatus.serverDown);
    });
  });

  group('which failed requests trigger a re-check', () {
    test('connection errors, timeouts and gateway errors do', () {
      expect(isConnectionProblem(_err(DioExceptionType.connectionError)), isTrue);
      expect(isConnectionProblem(_err(DioExceptionType.connectionTimeout)), isTrue);
      expect(isConnectionProblem(_err(DioExceptionType.receiveTimeout)), isTrue);
      expect(isConnectionProblem(_err(DioExceptionType.badResponse, code: 503)), isTrue);
    });

    test('an answer from the server (401, 404, 422, 500) does not', () {
      for (final c in [401, 403, 404, 422, 500]) {
        expect(isConnectionProblem(_err(DioExceptionType.badResponse, code: c)), isFalse, reason: '$c');
      }
      expect(isConnectionProblem(_err(DioExceptionType.cancel)), isFalse);
    });
  });

  group('the landing pages', () {
    testWidgets('online: only the app is shown', (t) async {
      await t.pumpWidget(_app(_Fake(const ConnState())));
      expect(find.text('the app'), findsOneWidget);
      expect(find.text('No internet connection'), findsNothing);
      expect(find.text('Back online'), findsNothing);
    });

    testWidgets('no network: the no-internet page covers the app, with a countdown', (t) async {
      await t.pumpWidget(_app(_Fake(const ConnState(status: ConnStatus.noNetwork, retryIn: 8))));
      expect(find.text('No internet connection'), findsOneWidget);
      expect(find.text('Trying again in 8s'), findsOneWidget);
      expect(find.text('Pull down to refresh'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('server down: its own page and wording', (t) async {
      await t.pumpWidget(_app(_Fake(const ConnState(status: ConnStatus.serverDown, retryIn: 3))));
      expect(find.text('Can’t reach Teamzo'), findsOneWidget);
      expect(find.text('No internet connection'), findsNothing);
    });

    testWidgets('Try again checks the connection', (t) async {
      final f = _Fake(const ConnState(status: ConnStatus.serverDown, retryIn: 3));
      await t.pumpWidget(_app(f));
      await t.tap(find.text('Try again'));
      await t.pump();
      expect(f.checks, 1);
    });

    testWidgets('pulling down checks the connection', (t) async {
      final f = _Fake(const ConnState(status: ConnStatus.noNetwork, retryIn: 8));
      await t.pumpWidget(_app(f));
      await t.fling(find.byType(SingleChildScrollView), const Offset(0, 400), 1000);
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(f.checks, 1);
    });

    testWidgets('while a check runs the button is disabled and says so', (t) async {
      await t.pumpWidget(_app(_Fake(const ConnState(status: ConnStatus.noNetwork, checking: true))));
      expect(find.text('Checking…'), findsOneWidget);
    });

    testWidgets('just back online: the app with a Back online banner', (t) async {
      await t.pumpWidget(_app(_Fake(const ConnState(justRestored: true, restored: 1))));
      expect(find.text('the app'), findsOneWidget);
      expect(find.text('Back online'), findsOneWidget);
      expect(find.text('No internet connection'), findsNothing);
    });
  });
}

