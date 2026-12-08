import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'features/market/feed_lifecycle.dart';
import 'features/splash/splash_screen.dart';

class TradeApp extends StatelessWidget {
  const TradeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '021 Trade',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      themeMode: ThemeMode.light,
      builder: (context, child) => FeedLifecycle(child: child!),
      home: const AppStartGate(),
    );
  }
}
