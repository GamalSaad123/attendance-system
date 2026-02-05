/// Contract Entity
/// Represents an employee contract in the domain layer
class ContractEntity {
  final String id;
  final String userId;           // Prisma uses userId not employeeId
  final String? contractNumber;
  final String type;             // Prisma uses 'type' not 'contractType'
  final String status;
  final DateTime startDate;
  final DateTime? endDate;
  final DateTime? probationEndDate;
  
  // Salary fields - matching Prisma schema
  final double? basicSalary;
  final double? housingAllowance;
  final double? transportAllowance;
  final double? otherAllowances;
  final double? totalSalary;
  
  // Work info
  final String? contractJobTitle;
  final String? workLocation;
  final int workingHoursPerWeek;
  final int annualLeaveDays;
  final int noticePeriodDays;
  
  // Signatures
  final bool employeeSignature;
  final DateTime? employeeSignedAt;
  final bool employerSignature;
  final DateTime? employerSignedAt;
  
  // Qiwa integration
  final String? qiwaContractId;
  final String qiwaStatus;
  
  // Documents
  final String? documentUrl;
  final String? additionalTerms;
  final String? notes;
  
  // Termination
  final DateTime? terminatedAt;
  final String? terminationReason;
  
  final DateTime createdAt;
  final DateTime? updatedAt;

  const ContractEntity({
    required this.id,
    required this.userId,
    this.contractNumber,
    required this.type,
    required this.status,
    required this.startDate,
    this.endDate,
    this.probationEndDate,
    this.basicSalary,
    this.housingAllowance,
    this.transportAllowance,
    this.otherAllowances,
    this.totalSalary,
    this.contractJobTitle,
    this.workLocation,
    this.workingHoursPerWeek = 48,
    this.annualLeaveDays = 21,
    this.noticePeriodDays = 30,
    this.employeeSignature = false,
    this.employeeSignedAt,
    this.employerSignature = false,
    this.employerSignedAt,
    this.qiwaContractId,
    this.qiwaStatus = 'NOT_SUBMITTED',
    this.documentUrl,
    this.additionalTerms,
    this.notes,
    this.terminatedAt,
    this.terminationReason,
    required this.createdAt,
    this.updatedAt,
  });

  /// Factory constructor to create entity from JSON
  factory ContractEntity.fromJson(Map<String, dynamic> json) {
    return ContractEntity(
      id: json['id'] as String,
      userId: json['userId'] as String? ?? '',
      contractNumber: json['contractNumber'] as String?,
      type: json['type'] as String? ?? 'PERMANENT',
      status: json['status'] as String? ?? 'DRAFT',
      startDate: json['startDate'] != null 
          ? DateTime.parse(json['startDate']) 
          : DateTime.now(),
      endDate: json['endDate'] != null 
          ? DateTime.parse(json['endDate']) 
          : null,
      probationEndDate: json['probationEndDate'] != null
          ? DateTime.parse(json['probationEndDate'])
          : null,
      basicSalary: _parseDouble(json['basicSalary']),
      housingAllowance: _parseDouble(json['housingAllowance']),
      transportAllowance: _parseDouble(json['transportAllowance']),
      otherAllowances: _parseDouble(json['otherAllowances']),
      totalSalary: _parseDouble(json['totalSalary']),
      contractJobTitle: json['contractJobTitle'] as String?,
      workLocation: json['workLocation'] as String?,
      workingHoursPerWeek: (json['workingHoursPerWeek'] as num?)?.toInt() ?? 48,
      annualLeaveDays: (json['annualLeaveDays'] as num?)?.toInt() ?? 21,
      noticePeriodDays: (json['noticePeriodDays'] as num?)?.toInt() ?? 30,
      employeeSignature: json['employeeSignature'] as bool? ?? false,
      employeeSignedAt: json['employeeSignedAt'] != null 
          ? DateTime.parse(json['employeeSignedAt']) 
          : null,
      employerSignature: json['employerSignature'] as bool? ?? false,
      employerSignedAt: json['employerSignedAt'] != null 
          ? DateTime.parse(json['employerSignedAt']) 
          : null,
      qiwaContractId: json['qiwaContractId'] as String?,
      qiwaStatus: json['qiwaStatus'] as String? ?? 'NOT_SUBMITTED',
      documentUrl: json['documentUrl'] as String?,
      additionalTerms: json['additionalTerms'] as String?,
      notes: json['notes'] as String?,
      terminatedAt: json['terminatedAt'] != null
          ? DateTime.parse(json['terminatedAt'])
          : null,
      terminationReason: json['terminationReason'] as String?,
      createdAt: json['createdAt'] != null 
          ? DateTime.parse(json['createdAt']) 
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null 
          ? DateTime.parse(json['updatedAt']) 
          : null,
    );
  }

  /// Parse Decimal or num to double
  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  /// Get total salary (calculated if not set)
  double? get salary => totalSalary ?? 
      ((basicSalary ?? 0) + (housingAllowance ?? 0) + (transportAllowance ?? 0) + (otherAllowances ?? 0) > 0 
          ? (basicSalary ?? 0) + (housingAllowance ?? 0) + (transportAllowance ?? 0) + (otherAllowances ?? 0)
          : null);

  /// Check if contract requires employee signature
  bool get isPendingEmployeeSignature => status == 'PENDING_EMPLOYEE';

  /// Check if contract is active
  bool get isActive => status == 'ACTIVE';

  /// Check if contract is expired
  bool get isExpired => status == 'EXPIRED' || 
      (endDate != null && endDate!.isBefore(DateTime.now()) && status == 'ACTIVE');

  /// Get status label in Arabic
  String get statusLabel {
    switch (status) {
      case 'DRAFT': return 'مسودة';
      case 'PENDING_EMPLOYEE': return 'بانتظار توقيعك';
      case 'PENDING_EMPLOYER': return 'بانتظار توقيع صاحب العمل';
      case 'PENDING_QIWA': return 'بانتظار قوى';
      case 'ACTIVE': return 'نشط';
      case 'EXPIRED': return 'منتهي';
      case 'TERMINATED': return 'مُنهى';
      case 'RENEWED': return 'مجدد';
      case 'SUSPENDED': return 'معلق';
      case 'REJECTED': return 'مرفوض';
      default: return status;
    }
  }

  /// Get contract type label in Arabic (matching Prisma enum)
  String get contractTypeLabel {
    switch (type) {
      case 'PERMANENT': return 'دائم';
      case 'FIXED_TERM': return 'محدد المدة';
      case 'PART_TIME': return 'دوام جزئي';
      case 'SEASONAL': return 'موسمي';
      case 'PROBATION': return 'تحت التجربة';
      default: return type;
    }
  }

  /// Get Qiwa status label in Arabic (matching Prisma enum)
  String get qiwaStatusLabel {
    switch (qiwaStatus) {
      case 'NOT_SUBMITTED': return 'لم يُرفع';
      case 'PENDING': return 'قيد المراجعة';
      case 'AUTHENTICATED': return 'موثق';
      case 'REJECTED': return 'مرفوض';
      case 'EXPIRED': return 'منتهي الصلاحية';
      default: return qiwaStatus;
    }
  }

  /// Get contract terms for display
  String? get terms => additionalTerms;

  @override
  String toString() => 'ContractEntity(id: $id, type: $type, status: $status, salary: ***, jobTitle: $contractJobTitle)';
}
