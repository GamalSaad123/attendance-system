/// Checklist Item Entity - represents a single item in a task checklist
class TaskChecklistItemEntity {
  final String id;
  final String checklistId;
  final String content;
  final bool isCompleted;
  final int order;
  final DateTime? completedAt;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const TaskChecklistItemEntity({
    required this.id,
    required this.checklistId,
    required this.content,
    this.isCompleted = false,
    this.order = 0,
    this.completedAt,
    required this.createdAt,
    this.updatedAt,
  });

  factory TaskChecklistItemEntity.fromJson(Map<String, dynamic> json) {
    return TaskChecklistItemEntity(
      id: json['id'] ?? '',
      checklistId: json['checklistId'] ?? '',
      content: json['content'] ?? '',
      isCompleted: json['isCompleted'] ?? false,
      order: json['order'] ?? 0,
      completedAt: json['completedAt'] != null 
          ? DateTime.parse(json['completedAt']) 
          : null,
      createdAt: json['createdAt'] != null 
          ? DateTime.parse(json['createdAt']) 
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null 
          ? DateTime.parse(json['updatedAt']) 
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'checklistId': checklistId,
    'content': content,
    'isCompleted': isCompleted,
    'order': order,
  };
}

/// Checklist Entity - represents a checklist within a task
class TaskChecklistEntity {
  final String id;
  final String taskId;
  final String title;
  final int order;
  final List<TaskChecklistItemEntity> items;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const TaskChecklistEntity({
    required this.id,
    required this.taskId,
    required this.title,
    this.order = 0,
    this.items = const [],
    required this.createdAt,
    this.updatedAt,
  });

  factory TaskChecklistEntity.fromJson(Map<String, dynamic> json) {
    final itemsList = json['items'] as List<dynamic>? ?? [];
    return TaskChecklistEntity(
      id: json['id'] ?? '',
      taskId: json['taskId'] ?? '',
      title: json['title'] ?? '',
      order: json['order'] ?? 0,
      items: itemsList
          .map((item) => TaskChecklistItemEntity.fromJson(item as Map<String, dynamic>))
          .toList(),
      createdAt: json['createdAt'] != null 
          ? DateTime.parse(json['createdAt']) 
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null 
          ? DateTime.parse(json['updatedAt']) 
          : null,
    );
  }

  /// Get completion progress as 0.0 to 1.0
  double get completionProgress {
    if (items.isEmpty) return 0.0;
    final completed = items.where((item) => item.isCompleted).length;
    return completed / items.length;
  }

  /// Get count of completed items
  int get completedCount => items.where((item) => item.isCompleted).length;

  /// Get total count of items
  int get totalCount => items.length;

  Map<String, dynamic> toJson() => {
    'id': id,
    'taskId': taskId,
    'title': title,
    'order': order,
    'items': items.map((e) => e.toJson()).toList(),
  };
}
