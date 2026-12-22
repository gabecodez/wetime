import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'account.dart';
import 'board.dart';
import 'store.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb && Uri.base.queryParameters['privacy'] == '1') {
    runApp(const WeTimeApp(home: PrivacyPage()));
    return;
  }
  const mode = String.fromEnvironment('WETIME_MODE', defaultValue: 'demo');
  if (mode == 'demo') {
    runApp(WeTimeApp(home: DemoHome()));
    return;
  }
  try {
    if (mode == 'emulator') {
      const host = String.fromEnvironment('WETIME_EMULATOR_HOST');
      final emulatorHost = host.isNotEmpty
          ? host
          : !kIsWeb && defaultTargetPlatform == TargetPlatform.android
          ? '10.0.2.2'
          : '127.0.0.1';
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: 'demo-wetime-api-key',
          appId: '1:1234567890:${kIsWeb ? 'web' : 'android'}:demo',
          messagingSenderId: '1234567890',
          projectId: 'demo-wetime',
        ),
      );
      await FirebaseAuth.instance.useAuthEmulator(emulatorHost, 9099);
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: false,
      );
      FirebaseFirestore.instance.useFirestoreEmulator(emulatorHost, 8080);
      FirebaseFunctions.instance.useFunctionsEmulator(emulatorHost, 5001);
    } else if (mode == 'firebase') {
      const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
      const senderId = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
      const apiKey = kIsWeb
          ? String.fromEnvironment('FIREBASE_WEB_API_KEY')
          : String.fromEnvironment('FIREBASE_ANDROID_API_KEY');
      const appId = kIsWeb
          ? String.fromEnvironment('FIREBASE_WEB_APP_ID')
          : String.fromEnvironment('FIREBASE_ANDROID_APP_ID');
      if ([projectId, senderId, apiKey, appId].any((value) => value.isEmpty)) {
        throw StateError('WeTime needs its Firebase project settings.');
      }
      await Firebase.initializeApp(
        options: FirebaseOptions(
          apiKey: apiKey,
          appId: appId,
          messagingSenderId: senderId,
          projectId: projectId,
          authDomain: '$projectId.firebaseapp.com',
        ),
      );
      // Availability is private and can change rapidly. Use fresh server reads
      // after restarting or switching accounts on a shared device.
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: false,
      );
    } else {
      throw StateError('Unknown WeTime mode: $mode');
    }
    final deleteAccount =
        kIsWeb && Uri.base.queryParameters['delete-account'] == '1';
    runApp(WeTimeApp(home: AccountGate(deleteAccount: deleteAccount)));
  } catch (error) {
    debugPrint('WeTime startup failed: $error');
    runApp(
      const WeTimeApp(
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'WeTime could not connect. Check the app configuration and restart.',
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class WeTimeApp extends StatelessWidget {
  const WeTimeApp({required this.home, super.key});
  final Widget home;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'WeTime',
    debugShowCheckedModeBanner: false,
    theme: weTimeTheme(),
    home: home,
  );
}

class DemoHome extends StatefulWidget {
  const DemoHome({super.key});

  @override
  State<DemoHome> createState() => _DemoHomeState();
}

class _DemoHomeState extends State<DemoHome> {
  final _store = DemoStore();

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BoardScreen(store: _store, demo: true);
}
