import 'package:equatable/equatable.dart';
import 'eos_enums.dart';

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
DateTime _parseDateTime(dynamic value) {
  if (value == null) return DateTime.now();
  if (value is DateTime) return value;
  if (value is String) {
    return DateTime.tryParse(value) ?? DateTime.now();
  }
  return DateTime.now();
}

/// Custody Item Breakdown - تفاصيل العهدة
class CustodyItemBreakdown extends Equatable {
  final String id;
  final String name;
  final String code;
  final double value;
  final bool returned;

  const CustodyItemBreakdown({
    required this.id,
    required this.name,
    required this.code,
    required this.value,
    required this.returned,
  });

  factory CustodyItemBreakdown.fromJson(Map<String, dynamic> json) {
    return CustodyItemBreakdown(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      value: _parseDouble(json['value']),
      returned: json['returned'] == true,
    );
  }

  @override
  List<Object?> get props => [id, name, code, value, returned];
}

/// EOS Breakdown Entity - تفاصيل حساب نهاية الخدمة
/// 
/// Matches backend EosBreakdown interface (29 fields)
class EosBreakdownEntity extends Equatable {
  // Employee Info
  final String employeeId;
  final String employeeName;
  final DateTime hireDate;
  final DateTime lastWorkingDay;
  
  // Service Duration
  final int yearsOfService;
  final int monthsOfService;
  final int daysOfService;
  final int totalDaysOfService;
  
  // Salary Details
  final double baseSalary;
  final double housingAllowance;
  final double transportationAllowance;
  final double phoneAllowance;
  final double otherFixedAllowances;
  final double totalSalary;
  
  // EOS Calculation
  final EosReason reason;
  final double eosForFirst5Years;
  final double eosForRemaining;
  final double totalEos;
  final double eosAdjustmentFactor;
  final double adjustedEos;
  
  // Leave Payout
  final int remainingLeaveDays;
  final bool remainingLeaveDaysOverridden;
  final double leavePayout;
  
  // Deductions
  final double outstandingLoans;
  final double unreturnedCustodyValue;
  final List<CustodyItemBreakdown> custodyItems;
  final double outstandingDebts;
  final double unpaidPenalties;
  final double totalDeductions;
  
  // Final Amount
  final double netSettlement;

  const EosBreakdownEntity({
    required this.employeeId,
    required this.employeeName,
    required this.hireDate,
    required this.lastWorkingDay,
    required this.yearsOfService,
    required this.monthsOfService,
    required this.daysOfService,
    required this.totalDaysOfService,
    required this.baseSalary,
    required this.housingAllowance,
    required this.transportationAllowance,
    required this.phoneAllowance,
    required this.otherFixedAllowances,
    required this.totalSalary,
    required this.reason,
    required this.eosForFirst5Years,
    required this.eosForRemaining,
    required this.totalEos,
    required this.eosAdjustmentFactor,
    required this.adjustedEos,
    required this.remainingLeaveDays,
    required this.remainingLeaveDaysOverridden,
    required this.leavePayout,
    required this.outstandingLoans,
    required this.unreturnedCustodyValue,
    required this.custodyItems,
    required this.outstandingDebts,
    required this.unpaidPenalties,
    required this.totalDeductions,
    required this.netSettlement,
  });

  factory EosBreakdownEntity.fromJson(Map<String, dynamic> json) {
    return EosBreakdownEntity(
      employeeId: json['employeeId']?.toString() ?? '',
      employeeName: json['employeeName']?.toString() ?? '',
      hireDate: _parseDateTime(json['hireDate']),
      lastWorkingDay: _parseDateTime(json['lastWorkingDay']),
      yearsOfService: _parseInt(json['yearsOfService']),
      monthsOfService: _parseInt(json['monthsOfService']),
      daysOfService: _parseInt(json['daysOfService']),
      totalDaysOfService: _parseInt(json['totalDaysOfService']),
      baseSalary: _parseDouble(json['baseSalary']),
      housingAllowance: _parseDouble(json['housingAllowance']),
      transportationAllowance: _parseDouble(json['transportationAllowance']),
      phoneAllowance: _parseDouble(json['phoneAllowance']),
      otherFixedAllowances: _parseDouble(json['otherFixedAllowances']),
      totalSalary: _parseDouble(json['totalSalary']),
      reason: EosReason.fromValue(json['reason']?.toString() ?? 'TERMINATION'),
      eosForFirst5Years: _parseDouble(json['eosForFirst5Years']),
      eosForRemaining: _parseDouble(json['eosForRemaining']),
      totalEos: _parseDouble(json['totalEos']),
      eosAdjustmentFactor: _parseDouble(json['eosAdjustmentFactor']),
      adjustedEos: _parseDouble(json['adjustedEos']),
      remainingLeaveDays: _parseInt(json['remainingLeaveDays']),
      remainingLeaveDaysOverridden: json['remainingLeaveDaysOverridden'] == true,
      leavePayout: _parseDouble(json['leavePayout']),
      outstandingLoans: _parseDouble(json['outstandingLoans']),
      unreturnedCustodyValue: _parseDouble(json['unreturnedCustodyValue']),
      custodyItems: (json['custodyItems'] as List<dynamic>?)
          ?.map((e) => CustodyItemBreakdown.fromJson(e as Map<String, dynamic>))
          .toList() ?? [],
      outstandingDebts: _parseDouble(json['outstandingDebts']),
      unpaidPenalties: _parseDouble(json['unpaidPenalties']),
      totalDeductions: _parseDouble(json['totalDeductions']),
      netSettlement: _parseDouble(json['netSettlement']),
    );
  }

  /// Get formatted service duration string
  String get serviceDurationFormatted {
    final parts = <String>[];
    if (yearsOfService > 0) parts.add('$yearsOfService سنة');
    if (monthsOfService > 0) parts.add('$monthsOfService شهر');
    if (daysOfService > 0) parts.add('$daysOfService يوم');
    return parts.isEmpty ? '0 أيام' : parts.join(' و ');
  }

  /// Get adjustment reason based on factor
  String get adjustmentReasonText {
    if (eosAdjustmentFactor >= 1.0) return 'كامل المكافأة';
    if (eosAdjustmentFactor <= 0) return 'لا يستحق (أقل من سنتين)';
    if (eosAdjustmentFactor < 0.5) return 'ثلث المكافأة (2-5 سنوات)';
    return 'ثلثي المكافأة (5-10 سنوات)';
  }

  @override
  List<Object?> get props => [
    employeeId, employeeName, hireDate, lastWorkingDay,
    yearsOfService, monthsOfService, daysOfService, totalDaysOfService,
    baseSalary, housingAllowance, transportationAllowance, phoneAllowance,
    otherFixedAllowances, totalSalary, reason, eosForFirst5Years,
    eosForRemaining, totalEos, eosAdjustmentFactor, adjustedEos,
    remainingLeaveDays, remainingLeaveDaysOverridden, leavePayout,
    outstandingLoans, unreturnedCustodyValue, custodyItems,
    remainingLeaveDays, remainingLeaveDaysOverridden, leavePayout,
    outstandingLoans, unreturnedCustodyValue, custodyItems,
    outstandingDebts, unpaidPenalties, totalDeductions, netSettlement,
  ];

  @override
  String toString() => 'EosBreakdownEntity(employeeId: $employeeId, reason: $reason, netSettlement: ***, salary: ***)';
}
