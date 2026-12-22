import 'package:flutter/material.dart';
import 'package:snapseek/core/theme/app_theme.dart';
import 'package:snapseek/features/screenshots/presentation/home_screen.dart';

class SnapSeekApp extends StatelessWidget {
  const SnapSeekApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SnapSeek',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: const HomeScreen(),
    );
  }
}
