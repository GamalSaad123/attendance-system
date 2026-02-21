/// Sprint Entity - represents a sprint/iteration for task organization
class SprintEntity {
  final String id;
  final String name;
  final String? goal;
  final DateTime? startDate;
  final DateTime? endDate;
  final String status; // 'PLANNING', 'ACTIVE', 'COMPLETED', 'CANCELLED'
  final DateTime createdAt;

  const SprintEntity({
    required this.id,
    required this.name,
    this.goal,
    this.startDate,
    this.endDate,
    this.status = 'PLANNING',
    required this.createdAt,
  });

  factory SprintEntity.fromJson(Map<String, dynamic> json) {
    return SprintEntity(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      goal: json['goal'],
      startDate: json['startDate'] != null 
          ? DateTime.parse(json['startDate']) 
          : null,
      endDate: json['endDate'] != null 
          ? DateTime.parse(json['endDate']) 
          : null,
      status: json['status'] ?? 'PLANNING',
      createdAt: json['createdAt'] != null 
          ? DateTime.parse(json['createdAt']) 
          : DateTime.now(),
    );
  }

  /// Get status label in Arabic
  String get statusLabel {
    switch (status) {
      case 'PLANNING': return 'تخطيط';
      case 'ACTIVE': return 'نشط';
      case 'COMPLETED': return 'مكتمل';
      case 'CANCELLED': return 'ملغي';
      default: return status;
    }
  }

  /// Check if sprint is currently active
  bool get isActive => status == 'ACTIVE';
}
