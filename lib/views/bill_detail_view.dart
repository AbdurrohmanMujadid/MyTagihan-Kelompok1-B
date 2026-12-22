import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/bill_controller.dart';
import '../models/bill_model.dart';
import '../routes/app_routes.dart';

class BillDetailView extends StatelessWidget {
  const BillDetailView({super.key});

  Future<void> _confirmDelete(
    BuildContext context,
    BillController billController,
    BillModel bill,
  ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Tagihan'),
        content: Text('Yakin ingin menghapus tagihan "${bill.title}"?'),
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
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (shouldDelete != true) return;

    final deleted = await billController.deleteBill(bill);
    if (deleted) {
      Get.back();
      Get.snackbar(
        'Tagihan Dihapus',
        '"${bill.title}" telah dihapus.',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final billController = Get.find<BillController>();
    final arg = Get.arguments;
    final String? billId = arg is String
        ? arg
        : (arg is BillModel ? arg.id : null);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Tagihan'),
        actions: [
          Obx(() {
            final bill = billId == null
                ? null
                : billController.getBillById(billId);
            if (bill == null) return const SizedBox.shrink();
            return IconButton(
              tooltip: 'Edit tagihan',
              onPressed: () => Get.toNamed(
                AppRoutes.billForm,
                arguments: bill,
              ),
              icon: const Icon(Icons.edit_outlined),
            );
          }),
        ],
      ),
      body: Obx(() {
        final bill = billId == null
            ? null
            : billController.getBillById(billId);

        if (bill == null) {
          return const Center(
            child: Text('Data tagihan tidak ditemukan.'),
          );
        }

        final colorScheme = Theme.of(context).colorScheme;
        final textTheme = Theme.of(context).textTheme;
        final isOverdue = BillFormatters.isOverdue(bill);
        final isSaving = billController.isSaving.value;

        final Color statusBg;
        final Color statusFg;
        final IconData statusIcon;

        if (bill.isPaid) {
          statusBg = colorScheme.secondaryContainer;
          statusFg = colorScheme.onSecondaryContainer;
          statusIcon = Icons.check_circle_rounded;
        } else if (isOverdue) {
          statusBg = colorScheme.errorContainer;
          statusFg = colorScheme.onErrorContainer;
          statusIcon = Icons.warning_amber_rounded;
        } else {
          statusBg = colorScheme.primaryContainer;
          statusFg = colorScheme.onPrimaryContainer;
          statusIcon = Icons.schedule_rounded;
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: statusBg,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(statusIcon, color: statusFg, size: 22),
                      const SizedBox(width: 8),
                      Text(
                        BillFormatters.dueStatusLabel(bill),
                        style: textTheme.labelLarge?.copyWith(
                          color: statusFg,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    bill.title,
                    style: textTheme.titleLarge?.copyWith(
                      color: statusFg,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    BillFormatters.formatRupiah(bill.amount),
                    style: textTheme.headlineMedium?.copyWith(
                      color: statusFg,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _DetailRow(
                      icon: Icons.category_outlined,
                      label: 'Kategori',
                      value: bill.category,
                    ),
                    const Divider(height: 24),
                    _DetailRow(
                      icon: Icons.calendar_today_outlined,
                      label: 'Jatuh tempo',
                      value: BillFormatters.formatDateFull(bill.dueDate),
                    ),
                    const Divider(height: 24),
                    _DetailRow(
                      icon: Icons.repeat_rounded,
                      label: 'Siklus',
                      value: bill.cycle,
                    ),
                    const Divider(height: 24),
                    _DetailRow(
                      icon: Icons.notifications_outlined,
                      label: 'Pengingat',
                      value: BillFormatters.formatReminderLabel(
                        bill.remindDaysBefore,
                      ),
                    ),
                    const Divider(height: 24),
                    _DetailRow(
                      icon: Icons.update_rounded,
                      label: 'Terakhir diubah',
                      value: BillFormatters.formatDateTime(bill.updatedAt),
                    ),
                  ],
                ),
              ),
            ),
            if (bill.notes != null && bill.notes!.isNotEmpty) ...[
              const SizedBox(height: 16),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Catatan',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        bill.notes!,
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: isSaving
                  ? null
                  : () async {
                      final ok = await billController.togglePaidStatus(bill);
                      if (ok && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              bill.isPaid
                                  ? 'Tagihan dikembalikan ke Belum Lunas.'
                                  : 'Tagihan ditandai Lunas.',
                            ),
                          ),
                        );
                      }
                    },
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
              ),
              icon: Icon(
                bill.isPaid
                    ? Icons.undo_rounded
                    : Icons.check_circle_outline_rounded,
              ),
              label: Text(
                bill.isPaid ? 'Tandai Belum Lunas' : 'Tandai Lunas',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isSaving
                        ? null
                        : () => Get.toNamed(
                              AppRoutes.billForm,
                              arguments: bill,
                            ),
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Edit'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isSaving
                        ? null
                        : () => _confirmDelete(context, billController, bill),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colorScheme.error,
                    ),
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('Hapus'),
                  ),
                ),
              ],
            ),
          ],
        );
      }),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Icon(icon, size: 20, color: colorScheme.onSurfaceVariant),
        const SizedBox(width: 12),
        Text(
          label,
          style: textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}