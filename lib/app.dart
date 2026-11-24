import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tendra/routing/router.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';

/// Root widget: applies the Tendra theme and the router.
class TendraApp extends ConsumerWidget {
  const TendraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Tendra',
      debugShowCheckedModeBanner: false,
      theme: buildTendraTheme(),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
