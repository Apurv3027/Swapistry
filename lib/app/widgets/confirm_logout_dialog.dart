import 'package:flutter/material.dart';

/// Prompts the user to confirm logging out before invoking [onConfirm].
Future<void> confirmAndLogout(
  BuildContext context,
  Future<void> Function() onConfirm,
) async {
  final shouldLogout = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Confirm Logout'),
      content: const Text('Are you sure you want to logout of Swapistry?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Logout'),
        ),
      ],
    ),
  );

  if (shouldLogout == true) {
    await onConfirm();
  }
}
