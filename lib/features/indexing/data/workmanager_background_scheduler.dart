import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:snapseek/core/database/app_database.dart';
import 'package:snapseek/features/indexing/application/background_indexing_runner.dart';
import 'package:snapseek/features/indexing/application/ocr_screenshot_processor.dart';
import 'package:snapseek/features/indexing/data/mlkit_image_labeling_engine.dart';
import 'package:snapseek/features/indexing/data/mlkit_ocr_engine.dart';
import 'package:snapseek/features/screenshots/data/photo_manager_gallery_repository.dart';
import 'package:workmanager/workmanager.dart';

/// Task identifiers registered with Android WorkManager.
abstract final class BackgroundIndexingTasks {
  static const String periodicUniqueName = 'dev.yared.snapseek.periodic_index';
  static const String periodicTaskName = 'snapseek_periodic_index';
  static const String catchUpUniqueName = 'dev.yared.snapseek.catchup_index';
  static const String catchUpTaskName = 'snapseek_catchup_index';
}

/// Abstraction over platform background task scheduling (WorkManager on
/// Android, no-op/fake in tests).
abstract class BackgroundIndexingScheduler {
  Future<void> initialize();

  Future<void> schedulePeriodicIndexing();

  Future<void> scheduleCatchUpIndexing();

  Future<void> cancelAll();
}

/// Top-level WorkManager entry point executed in a headless background isolate.
///
/// Must remain a top-level function annotated with `@pragma('vm:entry-point')`
/// so AOT release builds preserve it. Never logs OCR text.
@pragma('vm:entry-point')
void snapseekWorkmanagerDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();

    if (taskName != BackgroundIndexingTasks.periodicTaskName &&
        taskName != BackgroundIndexingTasks.catchUpTaskName) {
      return true;
    }

    final database = AppDatabase.defaults();
    final ocrEngine = MlKitOcrEngine();
    final labelingEngine = MlKitImageLabelingEngine();

    try {
      // Background isolates have no Android Activity; skip interactive
      // permission checks and rely on OS-granted storage access.
      await PhotoManager.setIgnorePermissionCheck(true);

      final galleryRepository = PhotoManagerGalleryRepository();
      final processor = OcrScreenshotProcessor(
        galleryRepository: galleryRepository,
        ocrEngine: ocrEngine,
        imageLabelingEngine: labelingEngine,
      );

      final runner = BackgroundIndexingRunner(
        database: database,
        galleryRepository: galleryRepository,
        processor: processor,
      );
      await runner.run();
      return true;
    } catch (_) {
      // Best-effort background work: avoid tight OS retry loops if permissions
      // were revoked or the device is under memory pressure.
      return true;
    } finally {
      await ocrEngine.close();
      await labelingEngine.close();
      await database.close();
    }
  });
}

/// Android WorkManager implementation of [BackgroundIndexingScheduler].
class WorkmanagerBackgroundScheduler implements BackgroundIndexingScheduler {
  static final Constraints _batteryFriendlyConstraints = Constraints(
    networkType: NetworkType.notRequired,
    requiresBatteryNotLow: true,
  );

  @override
  Future<void> initialize() async {
    if (!Platform.isAndroid) {
      return;
    }
    await Workmanager().initialize(snapseekWorkmanagerDispatcher);
  }

  @override
  Future<void> schedulePeriodicIndexing() async {
    if (!Platform.isAndroid) {
      return;
    }
    await Workmanager().registerPeriodicTask(
      BackgroundIndexingTasks.periodicUniqueName,
      BackgroundIndexingTasks.periodicTaskName,
      frequency: const Duration(hours: 1),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      constraints: _batteryFriendlyConstraints,
    );
  }

  @override
  Future<void> scheduleCatchUpIndexing() async {
    if (!Platform.isAndroid) {
      return;
    }
    await Workmanager().registerOneOffTask(
      BackgroundIndexingTasks.catchUpUniqueName,
      BackgroundIndexingTasks.catchUpTaskName,
      initialDelay: const Duration(seconds: 15),
      existingWorkPolicy: ExistingWorkPolicy.keep,
      constraints: _batteryFriendlyConstraints,
    );
  }

  @override
  Future<void> cancelAll() async {
    if (!Platform.isAndroid) {
      return;
    }
    await Workmanager().cancelAll();
  }
}
