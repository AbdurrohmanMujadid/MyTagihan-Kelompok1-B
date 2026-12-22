import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../controllers/bill_controller.dart';
import '../models/bill_model.dart';
import '../routes/app_routes.dart';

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

  IconData _categoryIcon(String category) {
    switch (category) {
      case 'Kos/Hunian':
        return Icons.home_outlined;
      case 'Utilitas':
        return Icons.bolt_outlined;
      case 'Internet':
        return Icons.wifi_outlined;
      case 'Langganan':
        return Icons.subscriptions_outlined;
      default:
        return Icons.receipt_long_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final authController = Get.find<AuthController>();
    final billController = Get.find<BillController>();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      billController.onMainViewReady();
    });
    
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('MyTagihan'),
            Obx(
              () => Text(
                'Halo, ${authController.displayName}',
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Tes notifikasi',
            onPressed: () => _showNotificationTestDialog(
              context,
              billController,
            ),
            icon: const Icon(Icons.notifications_outlined),
          ),
          Obx(() {
            final isSyncing = billController.isSyncing.value;
            return IconButton(
              tooltip: 'Sinkronkan dari cloud',
              onPressed: isSyncing
                  ? null
                  : () => billController.syncFromCloud(showErrorNotice: true),
              icon: isSyncing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.sync_rounded),
            );
          }),
          Obx(() {
            final isAuthLoading = authController.isLoading.value;
            return IconButton(
              tooltip: 'Keluar',
              onPressed: isAuthLoading
                  ? null
                  : () => _confirmLogout(context, authController),
              icon: const Icon(Icons.logout_rounded),
            );
          }),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Get.toNamed(AppRoutes.billForm),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tagihan'),
      ),
      body: Obx(() {
        final isLoading = billController.isLoading.value;
        final totalBills = billController.bills.length;
        final filtered = billController.filteredBills;
        final notice = billController.syncNotice.value;

        return RefreshIndicator(
          onRefresh: () => billController.syncFromCloud(showErrorNotice: true),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: _SummaryCard(
                    totalUnpaid: billController.totalUnpaidAmount,
                    unpaidCount: billController.unpaidCount,
                    overdueCount: billController.overdueCount,
                    paidCount: billController.paidCount,
                  ),
                ),
              ),
              if (notice != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.tertiaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.cloud_off_rounded,
                            size: 18,
                            color: colorScheme.onTertiaryContainer,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              notice,
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.onTertiaryContainer,
                              ),
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: billController.clearSyncNotice,
                            icon: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: colorScheme.onTertiaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: BillController.statusFilters.map((status) {
                      final isSelected =
                          billController.selectedStatusFilter.value == status;
                      return ChoiceChip(
                        label: Text(status),
                        selected: isSelected,
                        onSelected: (_) =>
                            billController.setStatusFilter(status),
                      );
                    }).toList(),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Row(
                    children: ['Semua', ...BillModel.categories].map((cat) {
                      final isSelected =
                          billController.selectedCategoryFilter.value == cat;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(cat),
                          selected: isSelected,
                          onSelected: (_) =>
                              billController.setCategoryFilter(cat),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              if (isLoading && totalBills == 0)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (totalBills == 0)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'Belum ada tagihan',
                    subtitle:
                        'Tekan tombol "+ Tagihan" di kanan bawah untuk mulai mencatat tagihan pertamamu.',
                  ),
                )
              else if (filtered.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _EmptyState(
                    icon: Icons.filter_alt_off_outlined,
                    title: 'Tidak ada hasil',
                    subtitle:
                        'Tidak ada tagihan yang cocok dengan filter yang sedang aktif.',
                    actionLabel: 'Reset filter',
                    onAction: billController.resetFilters,
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                  sliver: SliverList.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final bill = filtered[index];
                      return _BillCard(
                        bill: bill,
                        icon: _categoryIcon(bill.category),
                        onTap: () => Get.toNamed(
                          AppRoutes.billDetail,
                          arguments: bill.id,
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.totalUnpaid,
    required this.unpaidCount,
    required this.overdueCount,
    required this.paidCount,
  });

  final int totalUnpaid;
  final int unpaidCount;
  final int overdueCount;
  final int paidCount;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colorScheme.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Total Belum Lunas',
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            BillFormatters.formatRupiah(totalUnpaid),
            style: textTheme.headlineMedium?.copyWith(
              color: colorScheme.onPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _SummaryBadge(
                label: 'Belum lunas: $unpaidCount',
                backgroundColor: colorScheme.primaryContainer,
                textColor: colorScheme.onPrimaryContainer,
              ),
              if (overdueCount > 0)
                _SummaryBadge(
                  label: 'Terlambat: $overdueCount',
                  backgroundColor: colorScheme.errorContainer,
                  textColor: colorScheme.onErrorContainer,
                ),
              _SummaryBadge(
                label: 'Lunas: $paidCount',
                backgroundColor: colorScheme.surface,
                textColor: colorScheme.onSurface,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryBadge extends StatelessWidget {
  const _SummaryBadge({
    required this.label,
    required this.backgroundColor,
    required this.textColor,
  });

  final String label;
  final Color backgroundColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: textColor,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}

class _BillCard extends StatelessWidget {
  const _BillCard({
    required this.bill,
    required this.icon,
    required this.onTap,
  });

  final BillModel bill;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isOverdue = BillFormatters.isOverdue(bill);
    final isDueSoon = BillFormatters.isDueSoon(bill);

    final Color badgeBg;
    final Color badgeFg;
    if (bill.isPaid) {
      badgeBg = colorScheme.secondaryContainer;
      badgeFg = colorScheme.onSecondaryContainer;
    } else if (isOverdue) {
      badgeBg = colorScheme.errorContainer;
      badgeFg = colorScheme.onErrorContainer;
    } else if (isDueSoon) {
      badgeBg = colorScheme.tertiaryContainer;
      badgeFg = colorScheme.onTertiaryContainer;
    } else {
      badgeBg = colorScheme.surfaceContainerHighest;
      badgeFg = colorScheme.onSurfaceVariant;
    }

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: bill.isPaid
                      ? colorScheme.surfaceContainerHighest
                      : colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: bill.isPaid
                      ? colorScheme.onSurfaceVariant
                      : colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bill.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        decoration: bill.isPaid
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${bill.category} • ${bill.cycle}',
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.calendar_today_outlined,
                              size: 13,
                              color: colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              BillFormatters.formatDate(bill.dueDate),
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            BillFormatters.dueStatusLabel(bill),
                            style: textTheme.labelSmall?.copyWith(
                              color: badgeFg,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    BillFormatters.formatRupiah(bill.amount),
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: bill.isPaid
                          ? colorScheme.onSurfaceVariant
                          : colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Icon(
                    bill.isPaid
                        ? Icons.check_circle_rounded
                        : Icons.chevron_right_rounded,
                    size: 20,
                    color: bill.isPaid
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: colorScheme.outline),
            const SizedBox(height: 12),
            Text(
              title,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 14),
              OutlinedButton(
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}