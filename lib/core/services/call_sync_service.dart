import 'dart:io';
import 'package:call_log/call_log.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:unichat_mobile_app/core/network/api.dart';
import 'package:unichat_mobile_app/core/storage/local_storage.dart';

/// Automatic call logging (Android only — iOS does not let apps read the call history).
/// Reads the phone's recent calls and sends them to the server, which keeps ONLY the calls with the signed-in person's own leads and logs them
/// (direction, how long, answered or not). Safe to run often: the server skips calls it already has, and we only send what is newer than last time.
class CallSyncService {
  CallSyncService._();
  static final instance = CallSyncService._();
  bool _busy = false;

  static bool get supported => !kIsWeb && Platform.isAndroid;
  static bool get enabled => supported && LocalStorage.getBool(LocalStorage.kAutoCallLog);

  /// Turns it on (asking for the call-history permission) or off. Returns whether it is on afterwards.
  Future<bool> setEnabled(bool on) async {
    if (!on) { await LocalStorage.setBool(LocalStorage.kAutoCallLog, false); return false; }
    if (!supported) return false;
    final st = await Permission.phone.request();   // READ_CALL_LOG sits in the Phone permission group
    final ok = st.isGranted;
    await LocalStorage.setBool(LocalStorage.kAutoCallLog, ok);
    if (ok) await LocalStorage.setString(LocalStorage.kAutoCallLogLast, DateTime.now().subtract(const Duration(hours: 12)).millisecondsSinceEpoch.toString());   // start with today's calls, not the whole history
    return ok;
  }

  /// Sends calls newer than the last sync. Returns how many were logged on leads (0 when off / nothing new).
  Future<int> sync() async {
    if (!enabled || _busy) return 0;
    _busy = true;
    try {
      if (!await Permission.phone.isGranted) return 0;
      final last = int.tryParse(LocalStorage.getString(LocalStorage.kAutoCallLogLast) ?? '') ?? DateTime.now().subtract(const Duration(hours: 12)).millisecondsSinceEpoch;
      final entries = await CallLog.query(dateFrom: last + 1);
      final calls = <Map<String, dynamic>>[];
      var newest = last;
      for (final e in entries) {
        final number = e.number ?? '';
        final ts = e.timestamp ?? 0;
        if (number.isEmpty || ts == 0) continue;
        final String? type = switch (e.callType) {
          CallType.incoming => 'incoming',
          CallType.outgoing => 'outgoing',
          CallType.missed || CallType.rejected || CallType.blocked => 'missed',
          _ => null,
        };
        if (type == null) continue;
        if (ts > newest) newest = ts;
        calls.add({'number': number, 'type': type, 'duration': e.duration ?? 0, 'at': DateTime.fromMillisecondsSinceEpoch(ts).toUtc().toIso8601String()});
      }
      if (calls.isEmpty) return 0;
      var logged = 0;
      for (var i = 0; i < calls.length; i += 200) {
        final res = await Api.raw.post('/leads/call-sync', data: {'calls': calls.sublist(i, i + 200 > calls.length ? calls.length : i + 200)});
        logged += (res.data is Map ? (res.data['logged'] as num?)?.toInt() : 0) ?? 0;
      }
      await LocalStorage.setString(LocalStorage.kAutoCallLogLast, newest.toString());   // only after the server has them, so a failed send is retried
      return logged;
    } catch (_) {
      return 0;
    } finally {
      _busy = false;
    }
  }
}
