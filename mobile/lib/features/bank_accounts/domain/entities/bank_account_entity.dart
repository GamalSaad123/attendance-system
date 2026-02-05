/// Bank Account Entity
/// Represents a bank account in the domain layer
class BankAccountEntity {
  final String id;
  final String userId;
  final String bankName;
  final String accountHolderName;
  final String iban;
  final String? accountNumber;
  final bool isPrimary;
  final bool isVerified;
  final DateTime? verifiedAt;
  final String? verifiedById;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const BankAccountEntity({
    required this.id,
    required this.userId,
    required this.bankName,
    required this.accountHolderName,
    required this.iban,
    this.accountNumber,
    required this.isPrimary,
    required this.isVerified,
    this.verifiedAt,
    this.verifiedById,
    required this.createdAt,
    this.updatedAt,
  });

  /// Factory constructor to create entity from JSON
  factory BankAccountEntity.fromJson(Map<String, dynamic> json) {
    return BankAccountEntity(
      id: json['id'] as String,
      userId: json['userId'] as String,
      bankName: json['bankName'] as String? ?? 'غير محدد',
      accountHolderName: json['accountHolderName'] as String? ?? '',
      iban: json['iban'] as String? ?? '',
      accountNumber: json['accountNumber'] as String?,
      isPrimary: json['isPrimary'] as bool? ?? false,
      isVerified: json['isVerified'] as bool? ?? false,
      verifiedAt: json['verifiedAt'] != null 
          ? DateTime.parse(json['verifiedAt']) 
          : null,
      verifiedById: json['verifiedById'] as String?,
      createdAt: json['createdAt'] != null 
          ? DateTime.parse(json['createdAt']) 
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null 
          ? DateTime.parse(json['updatedAt']) 
          : null,
    );
  }

  /// Convert entity to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'bankName': bankName,
      'accountHolderName': accountHolderName,
      'iban': iban,
      'accountNumber': accountNumber,
      'isPrimary': isPrimary,
      'isVerified': isVerified,
      'verifiedAt': verifiedAt?.toIso8601String(),
      'verifiedById': verifiedById,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  /// Get masked IBAN for display (privacy)
  String get maskedIban {
    if (iban.length < 8) return iban;
    return '${iban.substring(0, 4)} **** **** **** ${iban.substring(iban.length - 4)}';
  }

  /// Copy with method for immutability
  BankAccountEntity copyWith({
    String? id,
    String? userId,
    String? bankName,
    String? accountHolderName,
    String? iban,
    String? accountNumber,
    bool? isPrimary,
    bool? isVerified,
    DateTime? verifiedAt,
    String? verifiedById,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return BankAccountEntity(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      bankName: bankName ?? this.bankName,
      accountHolderName: accountHolderName ?? this.accountHolderName,
      iban: iban ?? this.iban,
      accountNumber: accountNumber ?? this.accountNumber,
      isPrimary: isPrimary ?? this.isPrimary,
      isVerified: isVerified ?? this.isVerified,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      verifiedById: verifiedById ?? this.verifiedById,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() => 'BankAccountEntity(id: $id, bankName: $bankName, accountHolder: ***, IBAN: ***)';
}
