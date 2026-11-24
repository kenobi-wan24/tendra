import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tendra/app.dart';

/// App entry point.
///
/// [ProviderScope] holds every Riverpod provider (ViewModels, repositories,
/// services). Firebase initialisation is added here on Day 2.
void main() {
  runApp(const ProviderScope(child: TendraApp()));
}
