import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';

class MainView extends StatelessWidget {
  const MainView({super.key});

  Future<void> _confirmLogout(
    BuildContext context,
    AuthController authController,
  ) async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar Akun'),
        content: const Text('Yakin ingin keluar dari akun MyTagihan?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (shouldLogout == true) {
      await authController.logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authController = Get.find<AuthController>();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('MyTagihan'),
        actions: [
          Obx(() {
            final isLoading = authController.isLoading.value;
            return IconButton(
              tooltip: 'Keluar',
              onPressed: isLoading
                  ? null
                  : () => _confirmLogout(context, authController),
              icon: const Icon(Icons.logout_rounded),
            );
          }),
        ],
      ),
      body: Obx(() {
        final user = authController.currentUser.value;
        final isLoading = authController.isLoading.value;
        final name = authController.displayName;

        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: colorScheme.primaryContainer,
                      child: Icon(
                        Icons.verified_user_rounded,
                        size: 32,
                        color: colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Halo, $name!',
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      user?.email ?? '-',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: SelectableText(
                        'UID: ${user?.uid ?? '-'}',
                        textAlign: TextAlign.center,
                        style: textTheme.bodySmall,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Autentikasi berhasil. Siap lanjut ke SQLite & Cloud Firestore.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 18),
                    OutlinedButton.icon(
                      onPressed: isLoading
                          ? null
                          : () => _confirmLogout(context, authController),
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text('Keluar'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}