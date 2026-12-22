import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snapseek/core/theme/app_theme.dart';
import 'package:snapseek/core/theme/theme_mode_controller.dart';
import 'package:snapseek/features/screenshots/presentation/home_screen.dart';

class SnapSeekApp extends ConsumerWidget {
  const SnapSeekApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'SnapSeek',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      home: const HomeScreen(),
    );
  }
}
