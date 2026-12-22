import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/bill_model.dart';
import '../routes/app_routes.dart';

class NotificationService {
  NotificationService._internal();

  static final NotificationService instance = NotificationService._internal();

  factory NotificationService() => instance;

  static const String _channelId = 'mytagihan_reminders';
  static const String _channelName = 'Pengingat Tagihan';
  static const String _channelDescription =
      'Notifikasi pengingat jatuh tempo tagihan MyTagihan';

  static const int _testNotificationId = 999001;
  static const int _reminderHour = 9;
  static const int _reminderMinute = 0;

  static const AndroidNotificationChannel _reminderChannel =
      AndroidNotificationChannel(
    _channelId,
    _channelName,
    description: _channelDescription,
    importance: Importance.high,
  );

  static const NotificationDetails _defaultDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  String? _pendingBillId;

  String? get pendingBillId => _pendingBillId;

  void clearPendingBillId() {
    _pendingBillId = null;
  }

  Future<void> initialize() async {
    if (_initialized) return;

    try {
      _configureLocalTimeZone();

      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidSettings);

      await _plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: _handleNotificationResponse,
      );

      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.createNotificationChannel(_reminderChannel);

      final launchDetails = await _plugin.getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp == true) {
        final payload = launchDetails?.notificationResponse?.payload?.trim();
        if (payload != null && payload.isNotEmpty) {
          _pendingBillId = payload;
        }
      }

      _initialized = true;
    } catch (e) {
      debugPrint('NotificationService init error: $e');
    }
  }

  void _configureLocalTimeZone() {
    tz_data.initializeTimeZones();
    final offsetHours = DateTime.now().timeZoneOffset.inHours;
    String locationName;

    if (offsetHours == 7) {
      locationName = 'Asia/Jakarta';
    } else if (offsetHours == 8) {
      locationName = 'Asia/Makassar';
    } else if (offsetHours == 9) {
      locationName = 'Asia/Jayapura';
    } else if (offsetHours == 0) {
      locationName = 'UTC';
    } else {
      locationName = 'Asia/Jakarta';
    }

    try {
      tz.setLocalLocation(tz.getLocation(locationName));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }
  }

  void _handleNotificationResponse(NotificationResponse response) {
    final billId = response.payload?.trim();
    if (billId == null || billId.isEmpty) return;

    if (Get.currentRoute == AppRoutes.main ||
        Get.currentRoute == AppRoutes.billDetail ||
        Get.currentRoute == AppRoutes.billForm) {
      Get.toNamed(AppRoutes.billDetail, arguments: billId);
    } else {
      _pendingBillId = billId;
    }
  }

  Future<bool> requestPermissions() async {
    if (!_initialized) await initialize();

    try {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (androidImpl == null) return true;

      final granted = await androidImpl.requestNotificationsPermission();
      return granted ?? false;
    } catch (e) {
      debugPrint('NotificationService permission error: $e');
      return false;
    }
  }

  Future<AndroidScheduleMode> _resolveScheduleMode() async {
    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final canExact = await androidImpl?.canScheduleExactNotifications() ?? false;
    return canExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  Future<void> scheduleBillReminder(BillModel bill) async {
    if (!_initialized) await initialize();

    try {
      await _plugin.cancel(id: bill.notificationId);

      if (bill.isPaid) return;

      final reminderDate = DateTime(
        bill.dueDate.year,
        bill.dueDate.month,
        bill.dueDate.day,
      ).subtract(Duration(days: bill.remindDaysBefore));

      final scheduledDate = tz.TZDateTime(
        tz.local,
        reminderDate.year,
        reminderDate.month,
        reminderDate.day,
        _reminderHour,
        _reminderMinute,
      );

      if (!scheduledDate.isAfter(tz.TZDateTime.now(tz.local))) return;

      final scheduleMode = await _resolveScheduleMode();
      final title = _buildReminderTitle(bill.remindDaysBefore);
      final body =
          '${bill.title} sebesar ${_formatRupiah(bill.amount)} perlu segera dibayar.';

      await _plugin.zonedSchedule(
        id: bill.notificationId,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: _defaultDetails,
        androidScheduleMode: scheduleMode,
        payload: bill.id,
      );
    } catch (e) {
      debugPrint('NotificationService schedule error: $e');
    }
  }

  Future<void> cancelBillReminder(int notificationId) async {
    if (!_initialized) await initialize();

    try {
      await _plugin.cancel(id: notificationId);
    } catch (e) {
      debugPrint('NotificationService cancel error: $e');
    }
  }

  Future<void> syncRemindersForBills(List<BillModel> bills) async {
    if (!_initialized) await initialize();

    try {
      final activeIds = bills
          .where((bill) => !bill.isPaid)
          .map((bill) => bill.notificationId)
          .toSet();

      final pending = await _plugin.pendingNotificationRequests();
      for (final request in pending) {
        if (request.id == _testNotificationId) continue;
        if (!activeIds.contains(request.id)) {
          await _plugin.cancel(id: request.id);
        }
      }

      for (final bill in bills) {
        await scheduleBillReminder(bill);
      }
    } catch (e) {
      debugPrint('NotificationService sync error: $e');
    }
  }

  Future<void> cancelAllReminders() async {
    if (!_initialized) await initialize();

    try {
      await _plugin.cancelAll();
    } catch (e) {
      debugPrint('NotificationService cancelAll error: $e');
    }
  }

  Future<bool> showTestNotification() async {
    final granted = await requestPermissions();
    if (!granted) return false;

    try {
      await _plugin.show(
        id: _testNotificationId,
        title: 'Pengingat MyTagihan Aktif',
        body: 'Notifikasi pengingat tagihan siap digunakan.',
        notificationDetails: _defaultDetails,
      );
      return true;
    } catch (e) {
      debugPrint('NotificationService test show error: $e');
      return false;
    }
  }

  Future<bool> scheduleTestReminder({int seconds = 5}) async {
    final granted = await requestPermissions();
    if (!granted) return false;

    try {
      await _plugin.cancel(id: _testNotificationId);
      final scheduleMode = await _resolveScheduleMode();
      final scheduledDate =
          tz.TZDateTime.now(tz.local).add(Duration(seconds: seconds));

      await _plugin.zonedSchedule(
        id: _testNotificationId,
        title: 'Tes Pengingat Tagihan',
        body: 'Ini simulasi pengingat MyTagihan ($seconds detik).',
        scheduledDate: scheduledDate,
        notificationDetails: _defaultDetails,
        androidScheduleMode: scheduleMode,
      );
      return true;
    } catch (e) {
      debugPrint('NotificationService test schedule error: $e');
      return false;
    }
  }

  String _buildReminderTitle(int daysBefore) {
    if (daysBefore == 0) return 'Tagihan jatuh tempo hari ini';
    if (daysBefore == 1) return 'Tagihan jatuh tempo besok';
    return 'Tagihan jatuh tempo $daysBefore hari lagi';
  }

  String _formatRupiah(int amount) {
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
}