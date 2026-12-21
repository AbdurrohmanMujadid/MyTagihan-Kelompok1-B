class BillModel {
  const BillModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.category,
    required this.amount,
    required this.dueDate,
    required this.cycle,
    required this.isPaid,
    required this.remindDaysBefore,
    required this.notificationId,
    this.notes,
    required this.updatedAt,
  });

  final String id;
  final String userId;
  final String title;
  final String category; // Kos/Hunian, Utilitas, Internet, Langganan, Lainnya
  final int amount;
  final DateTime dueDate;
  final String cycle; // Sekali, Bulanan, Tahunan
  final bool isPaid;
  final int remindDaysBefore; // 0 (Hari-H), 1 (H-1), 3 (H-3)
  final int notificationId;
  final String? notes;
  final DateTime updatedAt;

  static const List<String> categories = [
    'Kos/Hunian',
    'Utilitas',
    'Internet',
    'Langganan',
    'Lainnya',
  ];

  static const List<String> cycles = [
    'Sekali',
    'Bulanan',
    'Tahunan',
  ];

  Map<String, dynamic> toFirestoreMap() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'category': category,
      'amount': amount,
      'dueDate': dueDate.toIso8601String(),
      'cycle': cycle,
      'isPaid': isPaid,
      'remindDaysBefore': remindDaysBefore,
      'notificationId': notificationId,
      'notes': notes,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  Map<String, dynamic> toSqliteMap() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'category': category,
      'amount': amount,
      'dueDate': dueDate.toIso8601String(),
      'cycle': cycle,
      'isPaid': isPaid ? 1 : 0,
      'remindDaysBefore': remindDaysBefore,
      'notificationId': notificationId,
      'notes': notes,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory BillModel.fromMap(Map<String, dynamic> map) {
    final rawPaid = map['isPaid'];
    final bool parsedIsPaid = rawPaid is bool ? rawPaid : (rawPaid == 1);

    return BillModel(
      id: map['id'] as String,
      userId: map['userId'] as String,
      title: map['title'] as String,
      category: map['category'] as String,
      amount: (map['amount'] as num).toInt(),
      dueDate: DateTime.parse(map['dueDate'] as String),
      cycle: map['cycle'] as String,
      isPaid: parsedIsPaid,
      remindDaysBefore: (map['remindDaysBefore'] as num).toInt(),
      notificationId: (map['notificationId'] as num).toInt(),
      notes: map['notes'] as String?,
      updatedAt: DateTime.parse(map['updatedAt'] as String),
    );
  }

  BillModel copyWith({
    String? id,
    String? userId,
    String? title,
    String? category,
    int? amount,
    DateTime? dueDate,
    String? cycle,
    bool? isPaid,
    int? remindDaysBefore,
    int? notificationId,
    String? notes,
    DateTime? updatedAt,
  }) {
    return BillModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      dueDate: dueDate ?? this.dueDate,
      cycle: cycle ?? this.cycle,
      isPaid: isPaid ?? this.isPaid,
      remindDaysBefore: remindDaysBefore ?? this.remindDaysBefore,
      notificationId: notificationId ?? this.notificationId,
      notes: notes ?? this.notes,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}