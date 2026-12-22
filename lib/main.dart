import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snapseek/app/app.dart';
import 'package:snapseek/features/indexing/data/workmanager_background_scheduler.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await WorkmanagerBackgroundScheduler().initialize();
  } catch (_) {
    // Background indexing is a best-effort extra; never block app startup.
  }

  runApp(const ProviderScope(child: SnapSeekApp()));
}
