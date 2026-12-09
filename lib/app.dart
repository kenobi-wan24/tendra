import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tendra/routing/router.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/shell/widgets/startup_overlay.dart';

/// Root widget: applies the Tendra theme and the router.
class TendraApp extends ConsumerWidget {
  const TendraApp({super.key, this.firebaseUnavailable = false});

  final bool firebaseUnavailable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (firebaseUnavailable) {
      return MaterialApp(
        title: 'Tendra',
        debugShowCheckedModeBanner: false,
        theme: buildTendraTheme(),
        home: const Scaffold(
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.cloud_off_outlined, size: 42),
                    SizedBox(height: 16),
                    Text('Tendra could not connect to Firebase.'),
                    SizedBox(height: 8),
                    Text(
                      'Check your internet connection and Firebase setup, '
                      'then restart the app.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return MaterialApp.router(
      title: 'Tendra',
      debugShowCheckedModeBanner: false,
      theme: buildTendraTheme(),
      routerConfig: ref.watch(routerProvider),
      // The startup animation plays once over the first screen.
      builder: (context, child) =>
          StartupOverlay(child: child ?? const SizedBox.shrink()),
    );
  }
}
