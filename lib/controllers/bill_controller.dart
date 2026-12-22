import 'dart:async';
import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';

import '../models/bill_model.dart';
import '../routes/app_routes.dart';
import '../services/firestore_service.dart';
import '../services/local_db_service.dart';
import '../services/notification_service.dart';
import 'auth_controller.dart';

class BillFormatters {
  BillFormatters._();

  static const List<String> _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static const List<String> _fullMonths = [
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

  static String formatRupiah(int amount) {
    final isNegative = amount < 0;
    final digits = amount.abs().toString();
    final buffer = StringBuffer();

    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }

    return isNegative ? '-Rp ${buffer.toString()}' : 'Rp ${buffer.toString()}';
  }

  static String formatDate(DateTime date) {
    return '${date.day} ${_shortMonths[date.month - 1]} ${date.year}';
  }

  static String formatDateFull(DateTime date) {
    return '${date.day} ${_fullMonths[date.month - 1]} ${date.year}';
  }

  static String formatDateTime(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '${formatDate(date)}, $hour:$minute';
  }

  static String formatReminderLabel(int daysBefore) {
    if (daysBefore == 0) return 'Hari-H';
    return 'H-$daysBefore';
  }

  static int daysUntilDue(DateTime dueDate) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dueDate.year, dueDate.month, dueDate.day);
    return target.difference(today).inDays;
  }

  static bool isOverdue(BillModel bill) {
    return !bill.isPaid && daysUntilDue(bill.dueDate) < 0;
  }

  static bool isDueSoon(BillModel bill) {
    if (bill.isPaid) return false;
    final diff = daysUntilDue(bill.dueDate);
    return diff >= 0 && diff <= 3;
  }

  static String dueStatusLabel(BillModel bill) {
    if (bill.isPaid) return 'Lunas';

    final diff = daysUntilDue(bill.dueDate);
    if (diff < 0) return 'Terlambat ${diff.abs()} hari';
    if (diff == 0) return 'Hari ini';
    if (diff == 1) return 'Besok';
    return '$diff hari lagi';
  }
}

class BillController extends GetxController {
  BillController({
    LocalDbService? localDbService,
    FirestoreService? firestoreService,
    NotificationService? notificationService,
    AuthController? authController,
  })  : _localDbService = localDbService ?? LocalDbService.instance,
        _firestoreService = firestoreService ?? FirestoreService(),
        _notificationService =
            notificationService ?? NotificationService.instance,
        _authController = authController ?? Get.find<AuthController>();

  final LocalDbService _localDbService;
  final FirestoreService _firestoreService;
  final NotificationService _notificationService;
  final AuthController _authController;
  final Random _random = Random();

  static const List<String> statusFilters = [
    'Semua',
    'Belum Lunas',
    'Lunas',
  ];

  static const Duration _cloudTimeout = Duration(seconds: 6);

  final RxList<BillModel> bills = <BillModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool isSyncing = false.obs;
  final RxBool isSaving = false.obs;
  final RxnString syncNotice = RxnString();

  final RxString selectedStatusFilter = 'Semua'.obs;
  final RxString selectedCategoryFilter = 'Semua'.obs;

  Worker? _authWorker;
  String? _activeUid;
  bool _permissionAskedThisSession = false;

  List<BillModel> get filteredBills {
    final status = selectedStatusFilter.value;
    final category = selectedCategoryFilter.value;

    final items = bills.where((bill) {
      final matchesStatus = status == 'Semua' ||
          (status == 'Belum Lunas' && !bill.isPaid) ||
          (status == 'Lunas' && bill.isPaid);
      final matchesCategory =
          category == 'Semua' || bill.category == category;
      return matchesStatus && matchesCategory;
    }).toList();

    _sortBills(items);
    return items;
  }

  int get totalUnpaidAmount {
    var total = 0;
    for (final bill in bills) {
      if (!bill.isPaid) total += bill.amount;
    }
    return total;
  }

  int get unpaidCount => bills.where((bill) => !bill.isPaid).length;

  int get paidCount => bills.where((bill) => bill.isPaid).length;

  int get overdueCount =>
      bills.where((bill) => BillFormatters.isOverdue(bill)).length;

  @override
  void onInit() {
    super.onInit();
    _authWorker = ever<User?>(_authController.currentUser, _handleUserChanged);
    _handleUserChanged(_authController.currentUser.value);
  }

  @override
  void onClose() {
    _authWorker?.dispose();
    super.onClose();
  }

  void clearSyncNotice() {
    syncNotice.value = null;
  }

  void setStatusFilter(String status) {
    selectedStatusFilter.value = status;
  }

  void setCategoryFilter(String category) {
    selectedCategoryFilter.value = category;
  }

  void resetFilters() {
    selectedStatusFilter.value = 'Semua';
    selectedCategoryFilter.value = 'Semua';
  }

  BillModel? getBillById(String id) {
    for (final bill in bills) {
      if (bill.id == id) return bill;
    }
    return null;
  }

  Future<void> onMainViewReady() async {
    if (!_permissionAskedThisSession) {
      _permissionAskedThisSession = true;
      await _notificationService.requestPermissions();
    }

    final pendingId = _notificationService.pendingBillId;
    if (pendingId != null && _activeUid != null) {
      _notificationService.clearPendingBillId();
      Get.toNamed(AppRoutes.billDetail, arguments: pendingId);
    }
  }

  Future<bool> testInstantNotification() {
    return _notificationService.showTestNotification();
  }

  Future<bool> testDelayedNotification({int seconds = 5}) {
    return _notificationService.scheduleTestReminder(seconds: seconds);
  }

  void _handleUserChanged(User? user) {
    final nextUid = user?.uid;
    if (nextUid == _activeUid) return;

    _activeUid = nextUid;
    syncNotice.value = null;
    resetFilters();

    if (nextUid == null) {
      bills.clear();
      isLoading.value = false;
      isSyncing.value = false;
      _permissionAskedThisSession = false;
      unawaited(_notificationService.cancelAllReminders());
      return;
    }

    _initializeBillsForUser(nextUid);
  }

  Future<void> _initializeBillsForUser(String uid) async {
    isLoading.value = true;
    try {
      final localBills = await _localDbService.getBillsByUser(uid);
      if (_activeUid != uid) return;
      _sortBills(localBills);
      bills.assignAll(localBills);
      unawaited(_notificationService.syncRemindersForBills(localBills));
    } catch (_) {
      syncNotice.value = 'Gagal membaca cache lokal di perangkat.';
    } finally {
      if (_activeUid == uid) {
        isLoading.value = false;
      }
    }

    await syncFromCloud(showErrorNotice: true);
  }

  Future<void> syncFromCloud({bool showErrorNotice = true}) async {
    final uid = _activeUid;
    if (uid == null || isSyncing.value) return;

    isSyncing.value = true;
    try {
      final remoteBills = await _firestoreService
          .getBills(uid)
          .timeout(const Duration(seconds: 8));
      if (_activeUid != uid) return;

      await _localDbService.replaceBillsForUser(uid, remoteBills);
      _sortBills(remoteBills);
      bills.assignAll(remoteBills);
      unawaited(_notificationService.syncRemindersForBills(remoteBills));
      syncNotice.value = null;
    } on TimeoutException {
      if (showErrorNotice && _activeUid == uid) {
        syncNotice.value =
            'Menampilkan data offline. Koneksi ke cloud sedang lambat.';
      }
    } on FirestoreException catch (e) {
      if (showErrorNotice && _activeUid == uid) {
        syncNotice.value = e.message;
      }
    } catch (_) {
      if (showErrorNotice && _activeUid == uid) {
        syncNotice.value = 'Gagal menyinkronkan data dari cloud.';
      }
    } finally {
      isSyncing.value = false;
    }
  }

  Future<bool> addBill({
    required String title,
    required String category,
    required int amount,
    required DateTime dueDate,
    required String cycle,
    required int remindDaysBefore,
    String? notes,
  }) async {
    final uid = _activeUid;
    if (uid == null) {
      syncNotice.value = 'Sesi login tidak ditemukan. Silakan login ulang.';
      return false;
    }

    isSaving.value = true;
    try {
      final now = DateTime.now();
      final billId =
          'bill_${now.microsecondsSinceEpoch}_${_random.nextInt(9999)}';
      final normalizedDueDate =
          DateTime(dueDate.year, dueDate.month, dueDate.day);
      final trimmedNotes = notes?.trim();

      final newBill = BillModel(
        id: billId,
        userId: uid,
        title: title.trim(),
        category: category,
        amount: amount,
        dueDate: normalizedDueDate,
        cycle: cycle,
        isPaid: false,
        remindDaysBefore: remindDaysBefore,
        notificationId: billId.hashCode & 0x7fffffff,
        notes: (trimmedNotes == null || trimmedNotes.isEmpty)
            ? null
            : trimmedNotes,
        updatedAt: now,
      );

      await _localDbService.upsertBill(newBill);
      final updatedList = List<BillModel>.from(bills)..add(newBill);
      _sortBills(updatedList);
      bills.assignAll(updatedList);

      unawaited(_notificationService.scheduleBillReminder(newBill));

      await _tryCloudWrite(
        () => _firestoreService.saveBill(newBill).timeout(_cloudTimeout),
      );
      return true;
    } catch (_) {
      syncNotice.value = 'Gagal menyimpan tagihan. Silakan coba lagi.';
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  Future<bool> updateBill({
    required BillModel existing,
    required String title,
    required String category,
    required int amount,
    required DateTime dueDate,
    required String cycle,
    required int remindDaysBefore,
    String? notes,
  }) async {
    final uid = _activeUid;
    if (uid == null) return false;

    isSaving.value = true;
    try {
      final now = DateTime.now();
      final normalizedDueDate =
          DateTime(dueDate.year, dueDate.month, dueDate.day);
      final trimmedNotes = notes?.trim();

      final updatedBill = BillModel(
        id: existing.id,
        userId: existing.userId,
        title: title.trim(),
        category: category,
        amount: amount,
        dueDate: normalizedDueDate,
        cycle: cycle,
        isPaid: existing.isPaid,
        remindDaysBefore: remindDaysBefore,
        notificationId: existing.notificationId,
        notes: (trimmedNotes == null || trimmedNotes.isEmpty)
            ? null
            : trimmedNotes,
        updatedAt: now,
      );

      await _localDbService.upsertBill(updatedBill);
      final updatedList = bills
          .map((item) => item.id == updatedBill.id ? updatedBill : item)
          .toList();
      _sortBills(updatedList);
      bills.assignAll(updatedList);

      unawaited(_notificationService.scheduleBillReminder(updatedBill));

      await _tryCloudWrite(
        () => _firestoreService.saveBill(updatedBill).timeout(_cloudTimeout),
      );
      return true;
    } catch (_) {
      syncNotice.value = 'Gagal memperbarui tagihan. Silakan coba lagi.';
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  Future<bool> togglePaidStatus(BillModel bill) async {
    final uid = _activeUid;
    if (uid == null) return false;

    final nextPaid = !bill.isPaid;
    final now = DateTime.now();
    final updatedBill = bill.copyWith(
      isPaid: nextPaid,
      updatedAt: now,
    );

    try {
      await _localDbService.updatePaidStatus(
        id: bill.id,
        userId: uid,
        isPaid: nextPaid,
        updatedAt: now,
      );

      final updatedList = bills
          .map((item) => item.id == updatedBill.id ? updatedBill : item)
          .toList();
      _sortBills(updatedList);
      bills.assignAll(updatedList);

      if (nextPaid) {
        unawaited(_notificationService.cancelBillReminder(bill.notificationId));
      } else {
        unawaited(_notificationService.scheduleBillReminder(updatedBill));
      }

      await _tryCloudWrite(
        () => _firestoreService
            .updatePaidStatus(
              userId: uid,
              billId: bill.id,
              isPaid: nextPaid,
              updatedAt: now,
            )
            .timeout(_cloudTimeout),
      );
      return true;
    } catch (_) {
      syncNotice.value = 'Gagal memperbarui status pembayaran.';
      return false;
    }
  }

  Future<bool> deleteBill(BillModel bill) async {
    final uid = _activeUid;
    if (uid == null) return false;

    isSaving.value = true;
    try {
      await _localDbService.deleteBill(bill.id, userId: uid);
      bills.removeWhere((item) => item.id == bill.id);
      unawaited(_notificationService.cancelBillReminder(bill.notificationId));

      await _tryCloudWrite(
        () => _firestoreService
            .deleteBill(userId: uid, billId: bill.id)
            .timeout(_cloudTimeout),
      );
      return true;
    } catch (_) {
      syncNotice.value = 'Gagal menghapus tagihan.';
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> _tryCloudWrite(Future<void> Function() action) async {
    try {
      await action();
      syncNotice.value = null;
    } on TimeoutException {
      syncNotice.value =
          'Tersimpan lokal. Sinkronisasi ke cloud menunggu jaringan.';
    } on FirestoreException catch (e) {
      syncNotice.value = 'Tersimpan lokal. ${e.message}';
    } catch (_) {
      syncNotice.value = 'Tersimpan lokal. Gagal sinkronisasi ke cloud.';
    }
  }

  void _sortBills(List<BillModel> items) {
    items.sort((a, b) {
      if (a.isPaid != b.isPaid) {
        return a.isPaid ? 1 : -1;
      }
      final dateCompare = a.dueDate.compareTo(b.dueDate);
      if (dateCompare != 0) return dateCompare;
      return b.updatedAt.compareTo(a.updatedAt);
    });
  }
}