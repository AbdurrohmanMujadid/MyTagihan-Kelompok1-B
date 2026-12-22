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

    _titleController = TextEditingController(text: _editingBill?.title ?? '');
    _amountController = TextEditingController(
      text: _editingBill != null ? _editingBill.amount.toString() : '',
    );
    _notesController = TextEditingController(text: _editingBill?.notes ?? '');

    _selectedCategory =
        _editingBill?.category ?? BillModel.categories.first;
    final now = DateTime.now();
    _selectedDueDate = _editingBill?.dueDate ??
        DateTime(now.year, now.month, now.day).add(const Duration(days: 7));
    _selectedCycle = _editingBill?.cycle ?? 'Bulanan';
    _selectedRemindDays = _editingBill?.remindDaysBefore ?? 1;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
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

    final bool success;
    if (_isEditing) {
      success = await _billController.updateBill(
        existing: _editingBill!,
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
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Tagihan' : 'Tambah Tagihan'),
      ),
      body: SafeArea(
        child: Obx(() {
          final isSaving = _billController.isSaving.value;

          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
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
                const SizedBox(height: 16),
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
                const SizedBox(height: 20),
                Text(
                  'Kategori',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: BillModel.categories.map((category) {
                    final selected = _selectedCategory == category;
                    return ChoiceChip(
                      label: Text(category),
                      selected: selected,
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
                const SizedBox(height: 20),
                Text(
                  'Tanggal jatuh tempo',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: isSaving ? null : _pickDueDate,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.event_outlined),
                      suffixIcon: Icon(Icons.arrow_drop_down_rounded),
                    ),
                    child: Text(
                      BillFormatters.formatDateFull(_selectedDueDate),
                      style: textTheme.bodyLarge,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Siklus tagihan',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedButton<String>(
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
                const SizedBox(height: 20),
                Text(
                  'Pengingat notifikasi',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Pengingat dikirim otomatis pukul 09:00 sesuai pilihan di bawah.',
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedButton<int>(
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
                const SizedBox(height: 20),
                TextFormField(
                  controller: _notesController,
                  enabled: !isSaving,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Catatan (opsional)',
                    hintText: 'Contoh: Bayar via m-banking, ID pelanggan...',
                    alignLabelWithHint: true,
                    prefixIcon: Icon(Icons.notes_outlined),
                  ),
                ),
                const SizedBox(height: 28),
                FilledButton.icon(
                  onPressed: isSaving ? null : _submit,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                  ),
                  icon: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(
                    _isEditing ? 'Simpan Perubahan' : 'Simpan Tagihan',
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}