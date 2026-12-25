import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unichat_mobile_app/core/services/system_ui_controller.dart';
import 'package:unichat_mobile_app/core/storage/local_storage.dart';
import 'package:unichat_mobile_app/services/push_service.dart';
import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // A widget that fails while it is being drawn used to leave a blank box (a "white screen") with no hint why — in a release build there is no
  // red error page. Show what went wrong, in place of just that widget, so the rest of the screen still works and the cause can be reported.
  ErrorWidget.builder = (details) => Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.all(16),
        color: const Color(0xFFFFF7ED),
        child: Text(
          'This part of the screen could not be shown.\n${details.exceptionAsString().split('\n').first}',
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
          style: const TextStyle(fontSize: 12, color: Color(0xFF9A3412), decoration: TextDecoration.none, fontWeight: FontWeight.w500),
        ),
      );
  await LocalStorage.init();
  await Firebase.initializeApp();
  FirebaseMessaging.onBackgroundMessage(firebaseBackgroundHandler);
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await SystemUiController.apply();
  runApp(const ProviderScope(child: FlowexaApp()));
}