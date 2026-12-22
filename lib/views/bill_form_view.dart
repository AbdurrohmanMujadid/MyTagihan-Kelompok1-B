import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../controllers/bill_controller.dart';
import '../models/bill_model.dart';

class BillFormView extends StatefulWidget {
  const BillFormView({super.key});

  @override
  State<BillFormView> createState() => _BillFormViewState();
}

class _BillFormViewState extends State<BillFormView> {
  final _formKey = GlobalKey<FormState>();
  final _billController = Get.find<BillController>();

  late final BillModel? _editingBill;
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late final TextEditingController _notesController;

  late String _selectedCategory;
  late DateTime _selectedDueDate;
  late String _selectedCycle;
  late int _selectedRemindDays;

  bool get _isEditing => _editingBill != null;

  @override
  void initState() {
    super.initState();
    final arg = Get.arguments;
    _editingBill = arg is BillModel ? arg : null;
    final editing = _editingBill;

    _titleController = TextEditingController(text: editing?.title ?? '');
    _amountController = TextEditingController(
      text: editing != null ? editing.amount.toString() : '',
    );
    _notesController = TextEditingController(text: editing?.notes ?? '');

    _selectedCategory = editing?.category ?? BillModel.categories.first;
    final now = DateTime.now();
    _selectedDueDate = editing?.dueDate ??
        DateTime(now.year, now.month, now.day).add(const Duration(days: 7));
    _selectedCycle = editing?.cycle ?? 'Bulanan';
    _selectedRemindDays = editing?.remindDaysBefore ?? 1;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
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

  String _relativeDueHint(DateTime date) {
    final diff = BillFormatters.daysUntilDue(date);
    if (diff < 0) return 'Terlewat ${diff.abs()} hari yang lalu';
    if (diff == 0) return 'Jatuh tempo hari ini';
    if (diff == 1) return 'Jatuh tempo besok';
    return '$diff hari lagi';
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final initial = _selectedDueDate;
    final firstDate = initial.isBefore(DateTime(now.year - 2))
        ? initial
        : DateTime(now.year - 2);

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: DateTime(now.year + 10),
    );

    if (picked != null) {
      setState(() {
        _selectedDueDate = picked;
      });
    }
  }

  int? _parseAmount(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleaned.isEmpty) return null;
    return int.tryParse(cleaned);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final amount = _parseAmount(_amountController.text);
    if (amount == null || amount <= 0) return;

    final editing = _editingBill;
    final bool success;
    if (editing != null) {
      success = await _billController.updateBill(
        existing: editing,
        title: _titleController.text,
        category: _selectedCategory,
        amount: amount,
        dueDate: _selectedDueDate,
        cycle: _selectedCycle,
        remindDaysBefore: _selectedRemindDays,
        notes: _notesController.text,
      );
    } else {
      success = await _billController.addBill(
        title: _titleController.text,
        category: _selectedCategory,
        amount: amount,
        dueDate: _selectedDueDate,
        cycle: _selectedCycle,
        remindDaysBefore: _selectedRemindDays,
        notes: _notesController.text,
      );
    }

    if (success && mounted) {
      Get.back();
      Get.snackbar(
        _isEditing ? 'Tagihan Diperbarui' : 'Tagihan Ditambahkan',
        _isEditing
            ? 'Perubahan "${_titleController.text.trim()}" berhasil disimpan.'
            : '"${_titleController.text.trim()}" ditambahkan ke daftar tagihan.',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Tagihan' : 'Tambah Tagihan'),
      ),
      bottomNavigationBar: Container(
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
            child: Obx(() {
              final isSaving = _billController.isSaving.value;
              return FilledButton.icon(
                onPressed: isSaving ? null : _submit,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                ),
                icon: isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(
                  _isEditing ? 'Simpan Perubahan' : 'Simpan Tagihan',
                ),
              );
            }),
          ),
        ),
      ),
      body: Obx(() {
        final isSaving = _billController.isSaving.value;

        return Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              _SectionCard(
                title: 'Informasi Tagihan',
                icon: Icons.receipt_long_outlined,
                children: [
                  TextFormField(
                    controller: _titleController,
                    enabled: !isSaving,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Nama tagihan',
                      hintText: 'Contoh: Listrik PLN, WiFi Kos',
                      prefixIcon: Icon(Icons.title_rounded),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Nama tagihan wajib diisi.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _amountController,
                    enabled: !isSaving,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Nominal (Rupiah)',
                      hintText: 'Contoh: 150000',
                      prefixText: 'Rp ',
                      prefixIcon: Icon(Icons.payments_outlined),
                    ),
                    validator: (value) {
                      final parsed = _parseAmount(value ?? '');
                      if (parsed == null || parsed <= 0) {
                        return 'Masukkan nominal yang valid (lebih dari 0).';
                      }
                      return null;
                    },
                  ),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _amountController,
                    builder: (context, value, _) {
                      final parsed = _parseAmount(value.text);
                      if (parsed == null || parsed <= 0) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 6, left: 4),
                        child: Text(
                          'Preview: ${BillFormatters.formatRupiah(parsed)}',
                          style: textTheme.labelMedium?.copyWith(
                            color: const Color(0xFF0F766E),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Kategori',
                    style: textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF334743),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: BillModel.categories.map((category) {
                      final selected = _selectedCategory == category;
                      return ChoiceChip(
                        avatar: Icon(
                          _categoryIcon(category),
                          size: 16,
                          color: selected
                              ? const Color(0xFF0F766E)
                              : const Color(0xFF5A6D69),
                        ),
                        label: Text(category),
                        selected: selected,
                        showCheckmark: false,
                        onSelected: isSaving
                            ? null
                            : (_) {
                                setState(() {
                                  _selectedCategory = category;
                                });
                              },
                      );
                    }).toList(),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _SectionCard(
                title: 'Jadwal & Siklus',
                icon: Icons.event_outlined,
                children: [
                  Material(
                    color: const Color(0xFFF6F9F8),
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: isSaving ? null : _pickDueDate,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFD9E2E0)),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.calendar_today_outlined,
                              size: 20,
                              color: Color(0xFF0F766E),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Tanggal jatuh tempo',
                                    style: textTheme.labelSmall?.copyWith(
                                      color: const Color(0xFF637672),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    BillFormatters.formatDateFull(
                                      _selectedDueDate,
                                    ),
                                    style: textTheme.bodyLarge?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF132220),
                                    ),
                                  ),
                                  Text(
                                    _relativeDueHint(_selectedDueDate),
                                    style: textTheme.labelSmall?.copyWith(
                                      color: const Color(0xFF0F766E),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.edit_calendar_outlined,
                              color: Color(0xFF637672),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Siklus tagihan',
                    style: textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF334743),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<String>(
                      showSelectedIcon: false,
                      segments: BillModel.cycles
                          .map(
                            (cycle) => ButtonSegment<String>(
                              value: cycle,
                              label: Text(cycle),
                            ),
                          )
                          .toList(),
                      selected: {_selectedCycle},
                      onSelectionChanged: isSaving
                          ? null
                          : (selection) {
                              setState(() {
                                _selectedCycle = selection.first;
                              });
                            },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _SectionCard(
                title: 'Pengingat & Catatan',
                icon: Icons.notifications_outlined,
                children: [
                  Text(
                    'Pengingat dikirim otomatis pukul 09:00 sesuai pilihan:',
                    style: textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF60736F),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<int>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment<int>(value: 0, label: Text('Hari-H')),
                        ButtonSegment<int>(value: 1, label: Text('H-1')),
                        ButtonSegment<int>(value: 3, label: Text('H-3')),
                      ],
                      selected: {_selectedRemindDays},
                      onSelectionChanged: isSaving
                          ? null
                          : (selection) {
                              setState(() {
                                _selectedRemindDays = selection.first;
                              });
                            },
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _notesController,
                    enabled: !isSaving,
                    maxLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Catatan (opsional)',
                      hintText: 'Contoh: Bayar via m-banking, ID pelanggan...',
                      alignLabelWithHint: true,
                      prefixIcon: Padding(
                        padding: EdgeInsets.only(bottom: 40),
                        child: Icon(Icons.notes_outlined),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      }),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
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
              Icon(icon, size: 18, color: const Color(0xFF0F766E)),
              const SizedBox(width: 8),
              Text(
                title,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF132220),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}