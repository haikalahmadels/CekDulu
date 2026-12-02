import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../application/auth_controller.dart';

/// S-36: explains why an account is needed, then returns to where the user was
/// (PRD F-12 AC3). Resolves true once signed in.
Future<bool> ensureSignedIn(
  BuildContext context,
  WidgetRef ref, {
  required String reason,
}) async {
  if (ref.read(authProvider).value != null) return true;
  final go = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Perlu akun', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(reason, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.pop(context, 'login'),
              child: const Text('Masuk'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.pop(context, 'register'),
              child: const Text('Daftar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Nanti saja'),
            ),
          ],
        ),
      ),
    ),
  );
  if (go == null || !context.mounted) return false;
  return (await context.push<bool>('/auth/$go')) ?? false;
}
