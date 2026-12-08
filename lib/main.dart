import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';

void main() {
  runApp(
    ProviderScope(
      // Fail fast and show the error state instead of silently retrying.
      retry: (_, _) => null,
      child: const TradeApp(),
    ),
  );
}
