import 'dart:async';
import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/api_constants.dart';

/// What the app knows about its connection:
///   online      the phone has a network and the server answers
///   noNetwork   the phone has no network / no internet (airplane mode, wifi without internet, DNS failing)
///   serverDown  the phone is online but the Teamzo server does not answer (down, restarting, gateway error)
enum ConnStatus { online, noNetwork, serverDown }

/// Decides what a failed health check means. A response of any kind except a gateway error (502 / 503 / 504) means the server is up.
/// "Failed host lookup" (DNS) is the phone having no internet; any other failure to connect or a timeout is the server not answering.
ConnStatus classifyProbe({int? statusCode, DioException? error}) {
  if (error == null) return statusCode != null && const {502, 503, 504}.contains(statusCode) ? ConnStatus.serverDown : ConnStatus.online;
  final inner = error.error;
  if (inner is SocketException && ('${inner.message}${inner.osError?.message ?? ''}').toLowerCase().contains('lookup')) return ConnStatus.noNetwork;
  return ConnStatus.serverDown;
}

/// Is this failed request worth re-checking the connection for? (not a 4xx / validation / auth answer: those mean the server is there)
bool isConnectionProblem(DioException e) {
  if (e.type == DioExceptionType.connectionError || e.type == DioExceptionType.connectionTimeout || e.type == DioExceptionType.receiveTimeout || e.type == DioExceptionType.sendTimeout) return true;
  final code = e.response?.statusCode;
  return code != null && const {502, 503, 504}.contains(code);
}

class ConnState {
  const ConnState({this.status = ConnStatus.online, this.checking = false, this.retryIn = 0, this.restored = 0, this.justRestored = false});
  final ConnStatus status;

  /// A check is running right now.
  final bool checking;

  /// Seconds until the next automatic check while the connection is down.
  final int retryIn;

  /// Goes up by one every time the connection comes back, so screens can reload what failed while it was down.
  final int restored;

  /// true for a few seconds after it came back (the "Back online" banner).
  final bool justRestored;

  ConnState copy({ConnStatus? status, bool? checking, int? retryIn, int? restored, bool? justRestored}) =>
      ConnState(status: status ?? this.status, checking: checking ?? this.checking, retryIn: retryIn ?? this.retryIn, restored: restored ?? this.restored, justRestored: justRestored ?? this.justRestored);
}

/// Watches the connection and tells the app. It reacts to: the phone's network changing, the app coming back to the foreground,
/// a request that failed to connect (DioClient reports it), and a timer (every minute while online, every few seconds while down).
class ConnectivityController extends Notifier<ConnState> with WidgetsBindingObserver {
  static const _onlineEvery = Duration(seconds: 60);
  static const _steps = [3, 5, 8, 12, 15]; // seconds between automatic re-checks while down: starts quick, settles at 15

  final _probe = Dio(BaseOptions(connectTimeout: const Duration(seconds: 6), receiveTimeout: const Duration(seconds: 6), sendTimeout: const Duration(seconds: 6), validateStatus: (_) => true, headers: {'Accept': 'application/json'}));
  StreamSubscription<List<ConnectivityResult>>? _sub;
  Timer? _tick;
  Timer? _restoredTimer;
  Timer? _reportDebounce;
  bool _running = false;
  int _attempt = 0;
  bool _disposed = false;

  @override
  ConnState build() {
    WidgetsBinding.instance.addObserver(this);
    _sub = Connectivity().onConnectivityChanged.listen((_) => check());
    ref.onDispose(() {
      _disposed = true;
      WidgetsBinding.instance.removeObserver(this);
      _sub?.cancel();
      _tick?.cancel();
      _restoredTimer?.cancel();
      _reportDebounce?.cancel();
    });
    Future.microtask(check);
    return const ConnState();
  }

  @override
  // ignore: avoid_renaming_method_parameters — `state` is this notifier's own state here
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) check();
  }

  /// A request just failed to connect: confirm with a health check (once, even if many fail together).
  void reportFailure() {
    if (state.status != ConnStatus.online) return;
    _reportDebounce?.cancel();
    _reportDebounce = Timer(const Duration(milliseconds: 800), check);
  }

  /// Check now. [manual] = the person pulled down or pressed Try again.
  Future<void> check({bool manual = false}) async {
    if (_running || _disposed) return;
    _running = true;
    _tick?.cancel();
    state = state.copy(checking: true);
    ConnStatus next;
    try {
      final net = await Connectivity().checkConnectivity();
      next = net.isEmpty || net.every((r) => r == ConnectivityResult.none) ? ConnStatus.noNetwork : await _ping();
    } catch (_) {
      next = ConnStatus.noNetwork;
    }
    _running = false;
    if (_disposed) return;
    _apply(next);
  }

  /// GET {origin}/up — the server's health route. Fails open: a 404 / 401 / anything that is not a gateway error counts as "the server answered".
  Future<ConnStatus> _ping() async {
    try {
      final r = await _probe.get('${ApiConstants.laravelOrigin}/up');
      return classifyProbe(statusCode: r.statusCode);
    } on DioException catch (e) {
      return classifyProbe(error: e);
    } catch (_) {
      return ConnStatus.serverDown;
    }
  }

  void _apply(ConnStatus next) {
    final before = state.status;
    if (next == ConnStatus.online) {
      _attempt = 0;
      final back = before != ConnStatus.online;
      state = state.copy(status: ConnStatus.online, checking: false, retryIn: 0, restored: back ? state.restored + 1 : state.restored, justRestored: back ? true : state.justRestored);
      if (back) {
        _restoredTimer?.cancel();
        _restoredTimer = Timer(const Duration(seconds: 4), () { if (!_disposed) state = state.copy(justRestored: false); });
      }
      _tick = Timer(_onlineEvery, check);
    } else {
      if (next != before) _attempt = 0;
      final wait = _steps[_attempt.clamp(0, _steps.length - 1)];
      _attempt++;
      state = state.copy(status: next, checking: false, retryIn: wait, justRestored: false);
      _tick = Timer.periodic(const Duration(seconds: 1), (t) {
        if (_disposed) { t.cancel(); return; }
        final left = state.retryIn - 1;
        if (left <= 0) { t.cancel(); check(); } else { state = state.copy(retryIn: left); }
      });
    }
  }
}

final connectivityProvider = NotifierProvider<ConnectivityController, ConnState>(ConnectivityController.new);
