import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../controllers/bill_controller.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  String _getInitials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  Future<void> _copyUid(BuildContext context, String uid) async {
    await Clipboard.setData(ClipboardData(text: uid));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('UID berhasil disalin.')),
    );
  }

  Future<void> _showNotificationTestDialog(
    BuildContext context,
    BillController billController,
  ) async {
    final choice = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Tes Notifikasi'),
        content: const Text(
          'Pilih mode pengujian untuk memastikan izin & pengingat Android sudah aktif.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Tutup'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.of(dialogContext).pop('delayed'),
            child: const Text('Tunda 5 Detik'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop('instant'),
            child: const Text('Tampilkan Sekarang'),
          ),
        ],
      ),
    );

    if (choice == null || !context.mounted) return;

    final ok = choice == 'instant'
        ? await billController.testInstantNotification()
        : await billController.testDelayedNotification(seconds: 5);

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          !ok
              ? 'Izin notifikasi belum diberikan. Aktifkan di Pengaturan aplikasi.'
              : (choice == 'instant'
                  ? 'Notifikasi dikirim. Cek bilah notifikasi di atas.'
                  : 'Pengingat dijadwalkan dalam 5 detik. Coba keluar ke layar utama.'),
        ),
      ),
    );
  }

  Future<void> _confirmResetPassword(
    BuildContext context,
    AuthController authController,
    String? email,
  ) async {
    if (email == null || email.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Email akun tidak ditemukan.')),
      );
      return;
    }

    final shouldSend = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset Password'),
        content: Text('Kirim tautan reset password ke $email?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Kirim'),
          ),
        ],
      ),
    );

    if (shouldSend != true || !context.mounted) return;

    authController.clearError();
    final sent = await authController.sendPasswordReset(email);
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          sent
              ? 'Link reset password telah dikirim ke $email.'
              : (authController.errorMessage.value ??
                  'Gagal mengirim email reset password.'),
        ),
      ),
    );
  }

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
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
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
    final billController = Get.find<BillController>();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: const Text('Profil'),
      ),
      body: Obx(() {
        final user = authController.currentUser.value;
        final isAuthLoading = authController.isLoading.value;
        final isSyncing = billController.isSyncing.value;
        final name = authController.displayName;
        final email = user?.email ?? '-';
        final uid = user?.uid ?? '-';

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFE1E9E7)),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFF0D9488),
                              Color(0xFF115E59),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _getInitials(name),
                          style: textTheme.headlineSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF132220),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodyMedium?.copyWith(
                                color: const Color(0xFF60736F),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Material(
                    color: const Color(0xFFF4F7F6),
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: user == null ? null : () => _copyUid(context, uid),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.fingerprint_rounded,
                              size: 16,
                              color: Color(0xFF60736F),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'UID: $uid',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.labelSmall?.copyWith(
                                  color: const Color(0xFF4B5E5A),
                                  fontFamily: 'monospace',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(
                              Icons.copy_rounded,
                              size: 15,
                              color: Color(0xFF0F766E),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _ProfileStatCard(
                    label: 'Total',
                    value: '${billController.bills.length}',
                    color: const Color(0xFF132220),
                    bg: Colors.white,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ProfileStatCard(
                    label: 'Belum lunas',
                    value: '${billController.unpaidCount}',
                    color: const Color(0xFF0F766E),
                    bg: Colors.white,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ProfileStatCard(
                    label: 'Lunas',
                    value: '${billController.paidCount}',
                    color: const Color(0xFF047857),
                    bg: Colors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _MenuGroupCard(
              title: 'Data & Pengingat',
              children: [
                _MenuTile(
                  icon: Icons.sync_rounded,
                  iconBg: const Color(0xFFCCFBF1),
                  iconFg: const Color(0xFF0F766E),
                  title: 'Sinkronkan data cloud',
                  subtitle: isSyncing
                      ? 'Sedang menyinkronkan dengan Firestore...'
                      : 'Perbarui cache lokal dari Cloud Firestore',
                  trailing: isSyncing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : null,
                  onTap: isSyncing
                      ? null
                      : () async {
                          await billController.syncFromCloud(
                            showErrorNotice: true,
                          );
                          if (!context.mounted) return;
                          final notice = billController.syncNotice.value;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                notice ?? 'Data berhasil disinkronkan.',
                              ),
                            ),
                          );
                        },
                ),
                const Divider(height: 1, indent: 66, color: Color(0xFFECF1F0)),
                _MenuTile(
                  icon: Icons.notifications_outlined,
                  iconBg: const Color(0xFFFEF3C7),
                  iconFg: const Color(0xFFB45309),
                  title: 'Tes notifikasi',
                  subtitle: 'Uji izin & pengingat tagihan Android',
                  onTap: () => _showNotificationTestDialog(
                    context,
                    billController,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _MenuGroupCard(
              title: 'Keamanan Akun',
              children: [
                _MenuTile(
                  icon: Icons.lock_reset_rounded,
                  iconBg: const Color(0xFFE0F2FE),
                  iconFg: const Color(0xFF0369A1),
                  title: 'Reset password',
                  subtitle: 'Kirim tautan ubah password ke email akun',
                  onTap: isAuthLoading
                      ? null
                      : () => _confirmResetPassword(
                            context,
                            authController,
                            user?.email,
                          ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: isAuthLoading
                  ? null
                  : () => _confirmLogout(context, authController),
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: colorScheme.error,
                minimumSize: const Size.fromHeight(50),
                side: BorderSide(
                  color: colorScheme.error.withValues(alpha: 0.4),
                ),
              ),
              icon: isAuthLoading
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colorScheme.error,
                      ),
                    )
                  : const Icon(Icons.logout_rounded),
              label: const Text('Keluar Akun'),
            ),
            const SizedBox(height: 20),
            Text(
              'MyTagihan v1.0.0',
              textAlign: TextAlign.center,
              style: textTheme.labelSmall?.copyWith(
                color: const Color(0xFF8A9B97),
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _ProfileStatCard extends StatelessWidget {
  const _ProfileStatCard({
    required this.label,
    required this.value,
    required this.color,
    required this.bg,
  });

  final String label;
  final String value;
  final Color color;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE1E9E7)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelSmall?.copyWith(
              color: const Color(0xFF60736F),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuGroupCard extends StatelessWidget {
  const _MenuGroupCard({
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title,
            style: textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: const Color(0xFF4B5E5A),
            ),
          ),
        ),
        Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFFE1E9E7)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        ),
      ],
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.iconBg,
    required this.iconFg,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconFg;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, size: 20, color: iconFg),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF132220),
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF60736F),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailing ??
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: Color(0xFF8A9B97),
                ),
          ],
        ),
      ),
    );
  }
}