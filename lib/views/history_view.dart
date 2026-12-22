import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/bill_controller.dart';
import '../models/bill_model.dart';
import '../routes/app_routes.dart';

class HistoryView extends StatefulWidget {
  const HistoryView({super.key});

  @override
  State<HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends State<HistoryView> {
  static const List<String> _monthNames = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  String _selectedCategory = 'Semua';

  List<_HistoryGroup> _groupByMonth(List<BillModel> paidBills) {
    final groups = <_HistoryGroup>[];

    for (final bill in paidBills) {
      final year = bill.updatedAt.year;
      final month = bill.updatedAt.month;
      if (groups.isEmpty ||
          groups.last.year != year ||
          groups.last.month != month) {
        groups.add(
          _HistoryGroup(
            year: year,
            month: month,
            label: '${_monthNames[month - 1]} $year',
            bills: [bill],
            totalAmount: bill.amount,
          ),
        );
      } else {
        groups.last.bills.add(bill);
        groups.last.totalAmount += bill.amount;
      }
    }

    return groups;
  }

  _HistoryCategoryStyle _styleForCategory(String category) {
    switch (category) {
      case 'Kos/Hunian':
        return const _HistoryCategoryStyle(
          icon: Icons.home_outlined,
          bg: Color(0xFFE0E7FF),
          fg: Color(0xFF4338CA),
        );
      case 'Utilitas':
        return const _HistoryCategoryStyle(
          icon: Icons.bolt_outlined,
          bg: Color(0xFFFEF3C7),
          fg: Color(0xFFB45309),
        );
      case 'Internet':
        return const _HistoryCategoryStyle(
          icon: Icons.wifi_outlined,
          bg: Color(0xFFE0F2FE),
          fg: Color(0xFF0369A1),
        );
      case 'Langganan':
        return const _HistoryCategoryStyle(
          icon: Icons.subscriptions_outlined,
          bg: Color(0xFFF3E8FF),
          fg: Color(0xFF7E22CE),
        );
      default:
        return const _HistoryCategoryStyle(
          icon: Icons.receipt_long_outlined,
          bg: Color(0xFFCCFBF1),
          fg: Color(0xFF0F766E),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final billController = Get.find<BillController>();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: const Text('Riwayat Pembayaran'),
        actions: [
          Obx(() {
            final isSyncing = billController.isSyncing.value;
            return IconButton(
              tooltip: 'Sinkronkan dari cloud',
              onPressed: isSyncing
                  ? null
                  : () => billController.syncFromCloud(showErrorNotice: true),
              icon: isSyncing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.sync_rounded),
            );
          }),
          const SizedBox(width: 4),
        ],
      ),
      body: Obx(() {
        final now = DateTime.now();
        final allPaidBills = billController.bills
            .where((bill) => bill.isPaid)
            .toList()
          ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

        var totalAllPaid = 0;
        var paidThisMonth = 0;
        for (final bill in allPaidBills) {
          totalAllPaid += bill.amount;
          if (bill.updatedAt.year == now.year &&
              bill.updatedAt.month == now.month) {
            paidThisMonth += bill.amount;
          }
        }

        final filteredPaid = _selectedCategory == 'Semua'
            ? allPaidBills
            : allPaidBills
                .where((bill) => bill.category == _selectedCategory)
                .toList();
        final groups = _groupByMonth(filteredPaid);

        return RefreshIndicator(
          onRefresh: () => billController.syncFromCloud(showErrorNotice: true),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: _HistorySummaryCard(
                    totalAllPaid: totalAllPaid,
                    paidThisMonth: paidThisMonth,
                    paidCount: allPaidBills.length,
                    currentMonthLabel: '${_monthNames[now.month - 1]} ${now.year}',
                  ),
                ),
              ),
              if (allPaidBills.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: SizedBox(
                      height: 38,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: BillModel.categories.length + 1,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final cat = index == 0
                              ? 'Semua'
                              : BillModel.categories[index - 1];
                          final isSelected = _selectedCategory == cat;
                          return _HistoryCategoryPill(
                            label: cat,
                            selected: isSelected,
                            onTap: () {
                              setState(() {
                                _selectedCategory = cat;
                              });
                            },
                          );
                        },
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                    child: Row(
                      children: [
                        Text(
                          'Log Tagihan Lunas',
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF132220),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFD1FAE5),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            '${filteredPaid.length}',
                            style: textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF047857),
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (_selectedCategory != 'Semua')
                          TextButton(
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                            ),
                            onPressed: () {
                              setState(() {
                                _selectedCategory = 'Semua';
                              });
                            },
                            child: const Text('Reset'),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
              if (allPaidBills.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: _HistoryEmptyState(
                    icon: Icons.history_rounded,
                    title: 'Belum ada riwayat lunas',
                    subtitle:
                        'Tagihan yang kamu tandai lunas di halaman Detail akan tercatat otomatis di sini berdasarkan bulan.',
                  ),
                )
              else if (filteredPaid.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _HistoryEmptyState(
                    icon: Icons.filter_alt_off_outlined,
                    title: 'Tidak ada riwayat cocok',
                    subtitle:
                        'Belum ada tagihan lunas untuk kategori $_selectedCategory.',
                    actionLabel: 'Tampilkan Semua',
                    onAction: () {
                      setState(() {
                        _selectedCategory = 'Semua';
                      });
                    },
                  ),
                )
              else ...[
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  sliver: SliverList.separated(
                    itemCount: groups.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      final group = groups[index];
                      return Material(
                        color: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                          side: const BorderSide(color: Color(0xFFE1E9E7)),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              color: const Color(0xFFF6FAF9),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          group.label,
                                          style: textTheme.titleSmall?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: const Color(0xFF132220),
                                          ),
                                        ),
                                        Text(
                                          '${group.bills.length} tagihan lunas',
                                          style: textTheme.labelSmall?.copyWith(
                                            color: const Color(0xFF60736F),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    BillFormatters.formatRupiah(
                                      group.totalAmount,
                                    ),
                                    style: textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF047857),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Divider(height: 1, color: Color(0xFFE6EEEC)),
                            for (var i = 0; i < group.bills.length; i++) ...[
                              _HistoryBillRow(
                                bill: group.bills[i],
                                style: _styleForCategory(
                                  group.bills[i].category,
                                ),
                                onTap: () => Get.toNamed(
                                  AppRoutes.billDetail,
                                  arguments: group.bills[i].id,
                                ),
                              ),
                              if (i < group.bills.length - 1)
                                const Divider(
                                  height: 1,
                                  indent: 68,
                                  color: Color(0xFFECF1F0),
                                ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                    child: Text(
                      'Pengelompokan bulan menggunakan waktu pembaruan terakhir saat tagihan ditandai lunas.',
                      textAlign: TextAlign.center,
                      style: textTheme.labelSmall?.copyWith(
                        color: const Color(0xFF7B8C88),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      }),
    );
  }
}

class _HistoryGroup {
  _HistoryGroup({
    required this.year,
    required this.month,
    required this.label,
    required this.bills,
    required this.totalAmount,
  });

  final int year;
  final int month;
  final String label;
  final List<BillModel> bills;
  int totalAmount;
}

class _HistoryCategoryStyle {
  const _HistoryCategoryStyle({
    required this.icon,
    required this.bg,
    required this.fg,
  });

  final IconData icon;
  final Color bg;
  final Color fg;
}

class _HistorySummaryCard extends StatelessWidget {
  const _HistorySummaryCard({
    required this.totalAllPaid,
    required this.paidThisMonth,
    required this.paidCount,
    required this.currentMonthLabel,
  });

  final int totalAllPaid;
  final int paidThisMonth;
  final int paidCount;
  final String currentMonthLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF047857),
            Color(0xFF065F46),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF047857).withValues(alpha: 0.2),
            blurRadius: 16,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.verified_rounded,
                size: 18,
                color: Color(0xFFA7F3D0),
              ),
              const SizedBox(width: 6),
              Text(
                'Total Tagihan Terbayar',
                style: textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.88),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            BillFormatters.formatRupiah(totalAllPaid),
            style: textTheme.headlineMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bulan ini ($currentMonthLabel)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelSmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        BillFormatters.formatRupiah(paidThisMonth),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 1,
                  height: 28,
                  color: Colors.white.withValues(alpha: 0.22),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Jumlah transaksi',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.labelSmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.8),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$paidCount tagihan',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.labelLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryBillRow extends StatelessWidget {
  const _HistoryBillRow({
    required this.bill,
    required this.style,
    required this.onTap,
  });

  final BillModel bill;
  final _HistoryCategoryStyle style;
  final VoidCallback onTap;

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
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: style.bg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(style.icon, size: 20, color: style.fg),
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
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF132220),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${bill.category} • ${bill.cycle}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF60736F),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        size: 13,
                        color: Color(0xFF059669),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          BillFormatters.formatDateTime(bill.updatedAt),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.labelSmall?.copyWith(
                            color: const Color(0xFF047857),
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
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF132220),
                  ),
                ),
                const SizedBox(height: 2),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: Color(0xFF8A9B97),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryCategoryPill extends StatelessWidget {
  const _HistoryCategoryPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFF047857) : Colors.white,
      borderRadius: BorderRadius.circular(99),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            border: Border.all(
              color: selected
                  ? const Color(0xFF047857)
                  : const Color(0xFFD9E2E0),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? Colors.white : const Color(0xFF3E524E),
            ),
          ),
        ),
      ),
    );
  }
}

class _HistoryEmptyState extends StatelessWidget {
  const _HistoryEmptyState({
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
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: const Color(0xFFD1FAE5),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                icon,
                size: 34,
                color: const Color(0xFF047857),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: const Color(0xFF132220),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: const Color(0xFF60736F),
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: onAction,
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                ),
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}