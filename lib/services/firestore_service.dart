import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/bill_model.dart';

typedef _JsonMap = Map<String, dynamic>;

class FirestoreException implements Exception {
  const FirestoreException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}

class FirestoreService {
  FirestoreService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  static const int _maxBatchSize = 450;

  CollectionReference<_JsonMap> _billsCollection(String userId) {
    return _firestore.collection('users').doc(userId).collection('bills');
  }

  BillModel _docToBill(
    QueryDocumentSnapshot<_JsonMap> doc,
    String userId,
  ) {
    final data = Map<String, dynamic>.from(doc.data());
    data['id'] ??= doc.id;
    data['userId'] ??= userId;
    return BillModel.fromMap(data);
  }

  /// Menyimpan tagihan baru atau menimpa data tagihan yang sudah ada.
  Future<void> saveBill(BillModel bill) async {
    try {
      await _billsCollection(bill.userId)
          .doc(bill.id)
          .set(bill.toFirestoreMap());
    } on FirebaseException catch (e) {
      throw FirestoreException(_mapErrorMessage(e), code: e.code);
    } catch (_) {
      throw const FirestoreException(
        'Gagal menyimpan tagihan ke cloud. Coba lagi.',
      );
    }
  }

  Future<void> saveBillsBatch(String userId, List<BillModel> bills) async {
    final userBills = bills.where((bill) => bill.userId == userId).toList();
    if (userBills.isEmpty) return;

    try {
      for (var i = 0; i < userBills.length; i += _maxBatchSize) {
        final end = (i + _maxBatchSize < userBills.length)
            ? i + _maxBatchSize
            : userBills.length;
        final chunk = userBills.sublist(i, end);

        final batch = _firestore.batch();
        final col = _billsCollection(userId);
        for (final bill in chunk) {
          batch.set(col.doc(bill.id), bill.toFirestoreMap());
        }
        await batch.commit();
      }
    } on FirebaseException catch (e) {
      throw FirestoreException(_mapErrorMessage(e), code: e.code);
    } catch (_) {
      throw const FirestoreException(
        'Gagal menyinkronkan tagihan ke cloud. Coba lagi.',
      );
    }
  }

  Future<List<BillModel>> getBills(String userId) async {
    try {
      final snapshot = await _billsCollection(userId)
          .orderBy('dueDate', descending: false)
          .get();
      return snapshot.docs.map((doc) => _docToBill(doc, userId)).toList();
    } on FirebaseException catch (e) {
      throw FirestoreException(_mapErrorMessage(e), code: e.code);
    } catch (_) {
      throw const FirestoreException(
        'Gagal mengambil data tagihan dari cloud.',
      );
    }
  }

  Stream<List<BillModel>> watchBills(String userId) {
    return _billsCollection(userId)
        .orderBy('dueDate', descending: false)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => _docToBill(doc, userId)).toList(),
        );
  }

  Future<BillModel?> getBillById({
    required String userId,
    required String billId,
  }) async {
    try {
      final doc = await _billsCollection(userId).doc(billId).get();
      final rawData = doc.data();
      if (!doc.exists || rawData == null) return null;

      final data = Map<String, dynamic>.from(rawData);
      data['id'] ??= doc.id;
      data['userId'] ??= userId;
      return BillModel.fromMap(data);
    } on FirebaseException catch (e) {
      throw FirestoreException(_mapErrorMessage(e), code: e.code);
    } catch (_) {
      throw const FirestoreException('Gagal mengambil detail tagihan.');
    }
  }

  Future<void> updatePaidStatus({
    required String userId,
    required String billId,
    required bool isPaid,
    required DateTime updatedAt,
  }) async {
    try {
      await _billsCollection(userId).doc(billId).update({
        'isPaid': isPaid,
        'updatedAt': updatedAt.toIso8601String(),
      });
    } on FirebaseException catch (e) {
      throw FirestoreException(_mapErrorMessage(e), code: e.code);
    } catch (_) {
      throw const FirestoreException('Gagal memperbarui status pembayaran.');
    }
  }

  Future<void> deleteBill({
    required String userId,
    required String billId,
  }) async {
    try {
      await _billsCollection(userId).doc(billId).delete();
    } on FirebaseException catch (e) {
      throw FirestoreException(_mapErrorMessage(e), code: e.code);
    } catch (_) {
      throw const FirestoreException('Gagal menghapus tagihan di cloud.');
    }
  }

  String _mapErrorMessage(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'Akses ditolak oleh aturan Firestore. Pastikan akun sudah login.';
      case 'unavailable':
      case 'deadline-exceeded':
        return 'Layanan cloud sedang tidak tersedia atau jaringan lambat.';
      case 'unauthenticated':
        return 'Sesi login tidak valid. Silakan login ulang.';
      case 'not-found':
        return 'Data tagihan tidak ditemukan di cloud.';
      default:
        return e.message ?? 'Kesalahan Firestore (${e.code}).';
    }
  }
}