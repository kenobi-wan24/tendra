import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';

import 'package:tendra/app.dart';

import 'package:tendra/firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  var firebaseUnavailable = false;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } on FirebaseException {
    firebaseUnavailable = true;
  } catch (_) {
    firebaseUnavailable = true;
  }

  runApp(
    ProviderScope(child: TendraApp(firebaseUnavailable: firebaseUnavailable)),
  );
}
