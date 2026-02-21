/// Debt Entity
/// Represents an employee debt in the domain layer
class DebtEntity {
  final String id;
  final String employeeId;
  final String companyId;
  final String sourceType;
  final String? reason;
  final String? notes;
  final double originalAmount;    // المبلغ الأصلي
  final double remainingBalance;  // المتبقي
  final String status;
  final String? sourceId;
  final String? periodId;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? settledAt;
  final List<DebtTransaction>? transactions;

  const DebtEntity({
    required this.id,
    required this.employeeId,
    required this.companyId,
    required this.sourceType,
    this.reason,
    this.notes,
    required this.originalAmount,
    required this.remainingBalance,
    required this.status,
    this.sourceId,
    this.periodId,
    required this.createdAt,
    this.updatedAt,
    this.settledAt,
    this.transactions,
  });

  /// Factory constructor to create entity from JSON
  factory DebtEntity.fromJson(Map<String, dynamic> json) {
    return DebtEntity(
      id: json['id'] as String,
      employeeId: json['employeeId'] as String? ?? '',
      companyId: json['companyId'] as String? ?? '',
      sourceType: json['sourceType'] as String? ?? 'MANUAL',
      reason: json['reason'] as String?,
      notes: json['notes'] as String?,
      originalAmount: _parseDouble(json['originalAmount'] ?? json['amount']),
      remainingBalance: _parseDouble(json['remainingBalance'] ?? json['remainingAmount']),
      status: json['status'] as String? ?? 'ACTIVE',
      sourceId: json['sourceId'] as String?,
      periodId: json['periodId'] as String?,
      createdAt: json['createdAt'] != null 
          ? DateTime.parse(json['createdAt']) 
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null 
          ? DateTime.parse(json['updatedAt']) 
          : null,
      settledAt: json['settledAt'] != null
          ? DateTime.parse(json['settledAt'])
          : null,
      transactions: json['transactions'] != null
          ? (json['transactions'] as List)
              .map((t) => DebtTransaction.fromJson(t as Map<String, dynamic>))
              .toList()
          : null,
    );
  }

  /// Parse Decimal or num to double
  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  /// Convert entity to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'employeeId': employeeId,
      'companyId': companyId,
      'sourceType': sourceType,
      'reason': reason,
      'notes': notes,
      'originalAmount': originalAmount,
      'remainingBalance': remainingBalance,
      'status': status,
      'sourceId': sourceId,
      'periodId': periodId,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'settledAt': settledAt?.toIso8601String(),
    };
  }

  /// Get paid amount (calculated)
  double get paidAmount => originalAmount - remainingBalance;

  /// Get payment progress (0.0 to 1.0)
  double get progress => originalAmount > 0 ? paidAmount / originalAmount : 0.0;

  /// Check if debt is fully paid
  bool get isPaid => remainingBalance <= 0 || status == 'PAID';

  /// Get status label in Arabic
  String get statusLabel {
    switch (status) {
      case 'ACTIVE': return 'نشط';
      case 'PAID': return 'مسدد';
      case 'SUSPENDED': return 'موقوف';
      case 'WRITTEN_OFF': return 'مشطوب';
      default: return status;
    }
  }

  /// Get source type label in Arabic
  String get sourceTypeLabel {
    switch (sourceType) {
      case 'ADVANCE': return 'سلفة';
      case 'CUSTODY': return 'عهدة';
      case 'SHORTFALL': return 'عجز';
      case 'OVERPAYMENT': return 'راتب زائد';
      case 'LOAN': return 'قرض';
      case 'MANUAL': return 'يدوي';
      case 'PAYROLL_DEFICIT': return 'عجز راتب';
      default: return sourceType;
    }
  }
}

/// Debt Transaction
class DebtTransaction {
  final String id;
  final String debtId;
  final double amount;
  final String type; // PAYMENT, DEDUCTION, WRITE_OFF, REFUND
  final String? description;
  final String? processedBy;
  final DateTime createdAt;

  const DebtTransaction({
    required this.id,
    required this.debtId,
    required this.amount,
    required this.type,
    this.description,
    this.processedBy,
    required this.createdAt,
  });

  factory DebtTransaction.fromJson(Map<String, dynamic> json) {
    return DebtTransaction(
      id: json['id'] as String,
      debtId: json['debtId'] as String? ?? json['ledgerId'] as String? ?? '',
      amount: DebtEntity._parseDouble(json['amount']),
      type: json['type'] as String? ?? 'PAYMENT',
      description: json['description'] as String?,
      processedBy: json['processedBy'] as String?,
      createdAt: json['createdAt'] != null 
          ? DateTime.parse(json['createdAt']) 
          : DateTime.now(),
    );
  }

  /// Get type label in Arabic
  String get typeLabel {
    switch (type) {
      case 'PAYMENT': return 'سداد';
      case 'DEDUCTION': return 'خصم من راتب';
      case 'WRITE_OFF': return 'شطب';
      case 'REFUND': return 'استرداد';
      default: return type;
    }
  }
}

/// Total debts summary
class TotalDebts {
  final double totalActiveDebts;

  const TotalDebts({
    required this.totalActiveDebts,
  });

  factory TotalDebts.fromJson(Map<String, dynamic> json) {
    return TotalDebts(
      totalActiveDebts: DebtEntity._parseDouble(json['totalActiveDebts']),
    );
  }
}
