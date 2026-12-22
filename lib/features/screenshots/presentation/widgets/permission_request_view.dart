import 'package:flutter/material.dart';
import 'package:snapseek/core/widgets/app_state_view.dart';

class PermissionRequestView extends StatelessWidget {
  const PermissionRequestView({
    required this.onRequestAccess,
    required this.onOpenSettings,
    super.key,
  });

  final VoidCallback onRequestAccess;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return AppStateView(
      icon: Icons.photo_library_outlined,
      title: 'Gallery access needed',
      message:
          'SnapSeek reads your screenshots on-device to index and search them. Your photos never leave your phone.',
      primaryAction: FilledButton.icon(
        onPressed: onRequestAccess,
        icon: const Icon(Icons.lock_open_outlined),
        label: const Text('Grant Access'),
      ),
      secondaryAction: TextButton(
        onPressed: onOpenSettings,
        child: const Text('Open Settings'),
      ),
    );
  }
}
