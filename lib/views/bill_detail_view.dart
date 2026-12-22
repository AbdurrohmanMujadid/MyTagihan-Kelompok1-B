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

    if (billId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Tagihan')),
        body: const Center(
          child: Text('Data tagihan tidak ditemukan.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Tagihan'),
        actions: [
          Obx(() {
            final bill = billController.getBillById(billId);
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
      bottomNavigationBar: Obx(() {
        final bill = billController.getBillById(billId);
        if (bill == null) return const SizedBox.shrink();

        final isSaving = billController.isSaving.value;
        final errorColor = Theme.of(context).colorScheme.error;

        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(
              top: BorderSide(color: Color(0xFFE1E9E7)),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FilledButton.icon(
                    onPressed: isSaving
                        ? null
                        : () async {
                            final wasPaid = bill.isPaid;
                            final ok =
                                await billController.togglePaidStatus(bill);
                            if (ok && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    wasPaid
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
                  const SizedBox(height: 10),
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
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Edit'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: isSaving
                              ? null
                              : () => _confirmDelete(
                                    context,
                                    billController,
                                    bill,
                                  ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: errorColor,
                            side: BorderSide(
                              color: errorColor.withValues(alpha: 0.4),
                            ),
                          ),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                          ),
                          label: const Text('Hapus'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      }),
      body: Obx(() {
        final bill = billController.getBillById(billId);
        if (bill == null) {
          return const Center(
            child: Text('Data tagihan tidak ditemukan.'),
          );
        }

        final textTheme = Theme.of(context).textTheme;
        final isOverdue = BillFormatters.isOverdue(bill);
        final isDueSoon = BillFormatters.isDueSoon(bill);

        final Color headerBg;
        final Color headerBorder;
        final Color accentFg;
        final Color pillBg;
        final IconData statusIcon;

        if (bill.isPaid) {
          headerBg = const Color(0xFFECFDF5);
          headerBorder = const Color(0xFFA7F3D0);
          accentFg = const Color(0xFF047857);
          pillBg = const Color(0xFFD1FAE5);
          statusIcon = Icons.check_circle_rounded;
        } else if (isOverdue) {
          headerBg = const Color(0xFFFEF2F2);
          headerBorder = const Color(0xFFFECACA);
          accentFg = const Color(0xFFB91C1C);
          pillBg = const Color(0xFFFEE2E2);
          statusIcon = Icons.warning_amber_rounded;
        } else if (isDueSoon) {
          headerBg = const Color(0xFFFFFBEB);
          headerBorder = const Color(0xFFFDE68A);
          accentFg = const Color(0xFFB45309);
          pillBg = const Color(0xFFFEF3C7);
          statusIcon = Icons.schedule_rounded;
        } else {
          headerBg = const Color(0xFFF0FDFA);
          headerBorder = const Color(0xFF99F6E4);
          accentFg = const Color(0xFF0F766E);
          pillBg = const Color(0xFFCCFBF1);
          statusIcon = Icons.receipt_long_rounded;
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: headerBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: headerBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: pillBg,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(statusIcon, color: accentFg, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          BillFormatters.dueStatusLabel(bill),
                          style: textTheme.labelMedium?.copyWith(
                            color: accentFg,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    bill.title,
                    style: textTheme.titleLarge?.copyWith(
                      color: const Color(0xFF132220),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${bill.category} • ${bill.cycle}',
                    style: textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF566965),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    BillFormatters.formatRupiah(bill.amount),
                    style: textTheme.headlineMedium?.copyWith(
                      color: accentFg,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE1E9E7)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Rincian Tagihan',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF132220),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _DetailRow(
                    icon: Icons.category_outlined,
                    label: 'Kategori',
                    value: bill.category,
                  ),
                  const Divider(height: 24, color: Color(0xFFECF1F0)),
                  _DetailRow(
                    icon: Icons.calendar_today_outlined,
                    label: 'Jatuh tempo',
                    value: BillFormatters.formatDateFull(bill.dueDate),
                  ),
                  const Divider(height: 24, color: Color(0xFFECF1F0)),
                  _DetailRow(
                    icon: Icons.repeat_rounded,
                    label: 'Siklus',
                    value: bill.cycle,
                  ),
                  const Divider(height: 24, color: Color(0xFFECF1F0)),
                  _DetailRow(
                    icon: Icons.notifications_outlined,
                    label: 'Pengingat',
                    value:
                        '${BillFormatters.formatReminderLabel(bill.remindDaysBefore)} (09:00)',
                  ),
                  const Divider(height: 24, color: Color(0xFFECF1F0)),
                  _DetailRow(
                    icon: Icons.update_rounded,
                    label: 'Terakhir diubah',
                    value: BillFormatters.formatDateTime(bill.updatedAt),
                  ),
                ],
              ),
            ),
            if (bill.notes != null && bill.notes!.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE1E9E7)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.notes_outlined,
                          size: 18,
                          color: Color(0xFF0F766E),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Catatan',
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF132220),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      bill.notes!,
                      style: textTheme.bodyMedium?.copyWith(
                        color: const Color(0xFF334743),
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],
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
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: const Color(0xFFF0F5F4),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, size: 17, color: const Color(0xFF0F766E)),
        ),
        const SizedBox(width: 12),
        Text(
          label,
          style: textTheme.bodyMedium?.copyWith(
            color: const Color(0xFF60736F),
          ),
        ),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: const Color(0xFF132220),
            ),
          ),
        ),
      ],
    );
  }
}