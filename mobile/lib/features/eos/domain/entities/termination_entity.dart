import 'package:equatable/equatable.dart';
import 'eos_enums.dart';
import 'eos_breakdown_entity.dart';

/// Parse Decimal, num, or String to double safely
/// Handles Prisma Decimal which serializes to String in JSON
double _parseDouble(dynamic value) {
  if (value == null) return 0.0;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0.0;
  return 0.0;
}

/// Parse to int safely
int _parseInt(dynamic value) {
  if (value == null) return 0;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

/// Parse DateTime safely
DateTime? _parseDateTimeNullable(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}

DateTime _parseDateTime(dynamic value) {
  return _parseDateTimeNullable(value) ?? DateTime.now();
}

/// Employee info for termination list
class TerminationEmployee extends Equatable {
  final String id;
  final String firstName;
  final String lastName;
  final String? employeeCode;
  final String? email;
  final DateTime? hireDate;

  const TerminationEmployee({
    required this.id,
    required this.firstName,
    required this.lastName,
    this.employeeCode,
    this.email,
    this.hireDate,
  });

  factory TerminationEmployee.fromJson(Map<String, dynamic> json) {
    return TerminationEmployee(
      id: json['id']?.toString() ?? '',
      firstName: json['firstName']?.toString() ?? '',
      lastName: json['lastName']?.toString() ?? '',
      employeeCode: json['employeeCode']?.toString(),
      email: json['email']?.toString(),
      hireDate: _parseDateTimeNullable(json['hireDate']),
    );
  }

  String get fullName => '$firstName $lastName';

  @override
  List<Object?> get props => [id, firstName, lastName, employeeCode, email, hireDate];
}

/// Approver info
class ApproverInfo extends Equatable {
  final String firstName;
  final String lastName;

  const ApproverInfo({
    required this.firstName,
    required this.lastName,
  });

  factory ApproverInfo.fromJson(Map<String, dynamic> json) {
    return ApproverInfo(
      firstName: json['firstName']?.toString() ?? '',
      lastName: json['lastName']?.toString() ?? '',
    );
  }

  String get fullName => '$firstName $lastName';

  @override
  List<Object?> get props => [firstName, lastName];
}

/// Termination Entity - طلب إنهاء الخدمات
class TerminationEntity extends Equatable {
  final String id;
  final String employeeId;
  final String companyId;
  final EosReason reason;
  final DateTime lastWorkingDay;
  final double baseSalary;
  final double yearsOfService;
  final double totalEos;
  final double adjustedEos;
  final double leavePayout;
  final int remainingLeave;
  final double outstandingLoans;
  final double netSettlement;
  final TerminationStatus status;
  final String? notes;
  final EosBreakdownEntity? calculationJson;
  
  // Timestamps
  final DateTime createdAt;
  final DateTime? hrApprovedAt;
  final DateTime? gmApprovedAt;
  final DateTime? approvedAt;
  final DateTime? paidAt;
  
  // Related entities
  final TerminationEmployee? employee;
  final ApproverInfo? createdBy;
  final ApproverInfo? hrApprovedBy;
  final ApproverInfo? gmApprovedBy;
  final ApproverInfo? approvedBy;
  final String? payslipId;

  const TerminationEntity({
    required this.id,
    required this.employeeId,
    required this.companyId,
    required this.reason,
    required this.lastWorkingDay,
    required this.baseSalary,
    required this.yearsOfService,
    required this.totalEos,
    required this.adjustedEos,
    required this.leavePayout,
    required this.remainingLeave,
    required this.outstandingLoans,
    required this.netSettlement,
    required this.status,
    this.notes,
    this.calculationJson,
    required this.createdAt,
    this.hrApprovedAt,
    this.gmApprovedAt,
    this.approvedAt,
    this.paidAt,
    this.employee,
    this.createdBy,
    this.hrApprovedBy,
    this.gmApprovedBy,
    this.approvedBy,
    this.payslipId,
  });

  factory TerminationEntity.fromJson(Map<String, dynamic> json) {
    return TerminationEntity(
      id: json['id']?.toString() ?? '',
      employeeId: json['employeeId']?.toString() ?? '',
      companyId: json['companyId']?.toString() ?? '',
      reason: EosReason.fromValue(json['reason']?.toString() ?? 'TERMINATION'),
      lastWorkingDay: _parseDateTime(json['lastWorkingDay']),
      baseSalary: _parseDouble(json['baseSalary']),
      yearsOfService: _parseDouble(json['yearsOfService']),
      totalEos: _parseDouble(json['totalEos']),
      adjustedEos: _parseDouble(json['adjustedEos']),
      leavePayout: _parseDouble(json['leavePayout']),
      remainingLeave: _parseInt(json['remainingLeave']),
      outstandingLoans: _parseDouble(json['outstandingLoans']),
      netSettlement: _parseDouble(json['netSettlement']),
      status: TerminationStatus.fromValue(json['status']?.toString() ?? 'PENDING'),
      notes: json['notes']?.toString(),
      calculationJson: json['calculationJson'] != null && json['calculationJson'] is Map
          ? EosBreakdownEntity.fromJson(json['calculationJson'] as Map<String, dynamic>) 
          : null,
      createdAt: _parseDateTime(json['createdAt']),
      hrApprovedAt: _parseDateTimeNullable(json['hrApprovedAt']),
      gmApprovedAt: _parseDateTimeNullable(json['gmApprovedAt']),
      approvedAt: _parseDateTimeNullable(json['approvedAt']),
      paidAt: _parseDateTimeNullable(json['paidAt']),
      employee: json['employee'] != null && json['employee'] is Map
          ? TerminationEmployee.fromJson(json['employee'] as Map<String, dynamic>) 
          : null,
      createdBy: json['createdBy'] != null && json['createdBy'] is Map
          ? ApproverInfo.fromJson(json['createdBy'] as Map<String, dynamic>) 
          : null,
      hrApprovedBy: json['hrApprovedBy'] != null && json['hrApprovedBy'] is Map
          ? ApproverInfo.fromJson(json['hrApprovedBy'] as Map<String, dynamic>) 
          : null,
      gmApprovedBy: json['gmApprovedBy'] != null && json['gmApprovedBy'] is Map
          ? ApproverInfo.fromJson(json['gmApprovedBy'] as Map<String, dynamic>) 
          : null,
      approvedBy: json['approvedBy'] != null && json['approvedBy'] is Map
          ? ApproverInfo.fromJson(json['approvedBy'] as Map<String, dynamic>) 
          : null,
      payslipId: json['payslipId']?.toString(),
    );
  }

  /// Get status color hex
  int get statusColorHex {
    switch (status) {
      case TerminationStatus.pending:
        return 0xFFFFA000; // Orange
      case TerminationStatus.hrApproved:
        return 0xFF2196F3; // Blue
      case TerminationStatus.approved:
        return 0xFF4CAF50; // Green
      case TerminationStatus.paid:
        return 0xFF9C27B0; // Purple
      case TerminationStatus.cancelled:
        return 0xFFF44336; // Red
    }
  }

  /// Get employee full name
  String get employeeFullName => employee?.fullName ?? 'غير معروف';

  @override
  List<Object?> get props => [
    id, employeeId, companyId, reason, lastWorkingDay, baseSalary,
    yearsOfService, totalEos, adjustedEos, leavePayout, remainingLeave,
    outstandingLoans, netSettlement, status, notes, createdAt,
  ];
}
