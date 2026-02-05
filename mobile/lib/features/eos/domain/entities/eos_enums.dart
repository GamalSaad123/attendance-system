/// EOS Reason Enum - سبب إنهاء الخدمة
/// 
/// Based on Saudi Labor Law and backend implementation
enum EosReason {
  /// استقالة - Employee resignation
  resignation('RESIGNATION', 'استقالة'),
  
  /// إنهاء خدمات - Company termination
  termination('TERMINATION', 'إنهاء خدمات'),
  
  /// انتهاء العقد - Contract end
  endOfContract('END_OF_CONTRACT', 'انتهاء العقد'),
  
  /// تقاعد - Retirement
  retirement('RETIREMENT', 'تقاعد'),
  
  /// وفاة - Death
  death('DEATH', 'وفاة');

  const EosReason(this.value, this.arabicName);
  
  final String value;
  final String arabicName;

  /// Create from API value
  static EosReason fromValue(String value) {
    return EosReason.values.firstWhere(
      (e) => e.value == value,
      orElse: () => EosReason.termination,
    );
  }
}

/// Termination Status - حالة طلب الإنهاء
enum TerminationStatus {
  /// معلق - Awaiting HR approval
  pending('PENDING', 'معلق'),
  
  /// موافقة HR - Approved by HR, awaiting GM
  hrApproved('HR_APPROVED', 'موافقة HR'),
  
  /// معتمد - Fully approved
  approved('APPROVED', 'معتمد'),
  
  /// مدفوع - Paid in payroll
  paid('PAID', 'مدفوع'),
  
  /// ملغي - Cancelled
  cancelled('CANCELLED', 'ملغي');

  const TerminationStatus(this.value, this.arabicName);
  
  final String value;
  final String arabicName;

  /// Create from API value
  static TerminationStatus fromValue(String value) {
    return TerminationStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => TerminationStatus.pending,
    );
  }
  
  /// Check if action can be taken
  bool get canApprove => this == pending || this == hrApproved;
  bool get canCancel => this == pending;
}
