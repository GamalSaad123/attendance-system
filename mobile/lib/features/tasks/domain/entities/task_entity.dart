import 'task_checklist_entity.dart';
import 'task_related_entities.dart';
import 'sprint_entity.dart';

/// Category Entity - represents a task category
class TaskCategoryEntity {
  final String id;
  final String name;
  final String? color;
  final String? icon;

  const TaskCategoryEntity({
    required this.id,
    required this.name,
    this.color,
    this.icon,
  });

  factory TaskCategoryEntity.fromJson(Map<String, dynamic> json) {
    return TaskCategoryEntity(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      color: json['color'],
      icon: json['icon'],
    );
  }
}

/// Task entity for mobile app - COMPLETE mapping to backend Task model
/// Backend returns: category, sprint, template, createdBy, assignee, assignments,
/// watchers, checklists (with items), comments, attachments, timeLogs, 
/// blockedTasks, blockingTasks
class TaskEntity {
  // Core fields
  final String id;
  final String title;
  final String? description;
  final String status;
  final String priority;
  
  // Dates
  final DateTime? dueDate;
  final DateTime? startDate;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? completedAt;
  
  // User relations
  final String? assigneeId;
  final TaskUserSummary? assignee;
  final String? createdById;
  final TaskUserSummary? createdBy;
  
  // Organization
  final String? categoryId;
  final TaskCategoryEntity? category;
  final String? sprintId;
  final SprintEntity? sprint;
  final String? templateId;
  
  // Estimation & Tracking
  final int? storyPoints;
  final double? estimatedHours;
  final double? progress; // 0.0 to 1.0 (converted from backend 0-100)
  final int? order;
  
  // Tags & Custom fields
  final List<String> tags;
  final Map<String, dynamic>? customFields;
  
  // Nested relations (from getTaskById)
  final List<TaskChecklistEntity> checklists;
  final List<TaskCommentEntity> comments;
  final List<TaskAttachmentEntity> attachments;
  final List<TaskTimeLogEntity> timeLogs;
  
  // Computed properties for legacy compatibility
  String? get assigneeName => assignee?.fullName;
  String? get createdByName => createdBy?.fullName;
  String? get categoryName => category?.name;
  String? get assigneeAvatar => assignee?.avatar;
  String? get createdByAvatar => createdBy?.avatar;

  TaskEntity({
    required this.id,
    required this.title,
    this.description,
    required this.status,
    required this.priority,
    this.dueDate,
    this.startDate,
    required this.createdAt,
    this.updatedAt,
    this.completedAt,
    this.assigneeId,
    this.assignee,
    this.createdById,
    this.createdBy,
    this.categoryId,
    this.category,
    this.sprintId,
    this.sprint,
    this.templateId,
    this.storyPoints,
    this.estimatedHours,
    this.progress,
    this.order,
    this.tags = const [],
    this.customFields,
    this.checklists = const [],
    this.comments = const [],
    this.attachments = const [],
    this.timeLogs = const [],
  });

  factory TaskEntity.fromJson(Map<String, dynamic> json) {
    // Parse nested user objects
    TaskUserSummary? parseUser(dynamic person) {
      if (person == null) return null;
      if (person is Map<String, dynamic>) {
        return TaskUserSummary.fromJson(person);
      }
      return null;
    }

    // Parse nested lists
    List<TaskChecklistEntity> parseChecklists(dynamic data) {
      if (data == null) return [];
      if (data is List) {
        return data
            .map((e) => TaskChecklistEntity.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      return [];
    }

    List<TaskCommentEntity> parseComments(dynamic data) {
      if (data == null) return [];
      if (data is List) {
        return data
            .map((e) => TaskCommentEntity.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      return [];
    }

    List<TaskAttachmentEntity> parseAttachments(dynamic data) {
      if (data == null) return [];
      if (data is List) {
        return data
            .map((e) => TaskAttachmentEntity.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      return [];
    }

    List<TaskTimeLogEntity> parseTimeLogs(dynamic data) {
      if (data == null) return [];
      if (data is List) {
        return data
            .map((e) => TaskTimeLogEntity.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      return [];
    }

    // Parse category
    TaskCategoryEntity? parseCategory(dynamic data) {
      if (data == null) return null;
      if (data is Map<String, dynamic>) {
        return TaskCategoryEntity.fromJson(data);
      }
      return null;
    }

    // Parse sprint
    SprintEntity? parseSprint(dynamic data) {
      if (data == null) return null;
      if (data is Map<String, dynamic>) {
        return SprintEntity.fromJson(data);
      }
      return null;
    }

    return TaskEntity(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      description: json['description'],
      status: json['status'] ?? 'TODO',
      priority: json['priority'] ?? 'MEDIUM',
      dueDate: json['dueDate'] != null ? DateTime.parse(json['dueDate']) : null,
      startDate: json['startDate'] != null ? DateTime.parse(json['startDate']) : null,
      createdAt: json['createdAt'] != null 
          ? DateTime.parse(json['createdAt']) 
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null 
          ? DateTime.parse(json['updatedAt']) 
          : null,
      completedAt: json['completedAt'] != null 
          ? DateTime.parse(json['completedAt']) 
          : null,
      assigneeId: json['assigneeId'],
      assignee: parseUser(json['assignee']),
      createdById: json['createdById'],
      createdBy: parseUser(json['createdBy']),
      categoryId: json['categoryId'],
      category: parseCategory(json['category']),
      sprintId: json['sprintId'],
      sprint: parseSprint(json['sprint']),
      templateId: json['templateId'],
      storyPoints: json['storyPoints'],
      estimatedHours: json['estimatedHours'] != null 
          ? (json['estimatedHours'] as num).toDouble() 
          : null,
      // Backend stores progress as 0-100, convert to 0-1 for mobile
      progress: json['progress'] != null 
          ? (json['progress'] as num).toDouble() / 100.0 
          : null,
      order: json['order'],
      tags: (json['tags'] as List<dynamic>?)?.cast<String>() ?? [],
      customFields: json['customFields'] as Map<String, dynamic>?,
      checklists: parseChecklists(json['checklists']),
      comments: parseComments(json['comments']),
      attachments: parseAttachments(json['attachments']),
      timeLogs: parseTimeLogs(json['timeLogs']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'status': status,
      'priority': priority,
      'dueDate': dueDate?.toIso8601String(),
      'startDate': startDate?.toIso8601String(),
      // Convert back to 0-100 for backend
      'progress': progress != null ? (progress! * 100).round() : null,
      'storyPoints': storyPoints,
      'estimatedHours': estimatedHours,
      'categoryId': categoryId,
      'sprintId': sprintId,
      'assigneeId': assigneeId,
      'tags': tags,
    };
  }

  /// Get checklist completion progress (0.0 to 1.0)
  double get checklistProgress {
    if (checklists.isEmpty) return 0.0;
    int totalItems = 0;
    int completedItems = 0;
    for (final checklist in checklists) {
      totalItems += checklist.items.length;
      completedItems += checklist.completedCount;
    }
    if (totalItems == 0) return 0.0;
    return completedItems / totalItems;
  }

  /// Get total logged hours
  double get totalLoggedHours {
    int totalMinutes = 0;
    for (final log in timeLogs) {
      totalMinutes += log.duration ?? 0;
    }
    return totalMinutes / 60.0;
  }

  /// Check if task is overdue
  bool get isOverdue => 
      dueDate != null && 
      dueDate!.isBefore(DateTime.now()) && 
      status != 'COMPLETED' && 
      status != 'CANCELLED';

  /// Get status display label in Arabic
  String get statusLabel {
    switch (status) {
      case 'BACKLOG': return 'قائمة الانتظار';
      case 'TODO': return 'للعمل';
      case 'IN_PROGRESS': return 'جاري العمل';
      case 'PENDING_REVIEW': return 'في انتظار المراجعة';
      case 'IN_REVIEW': return 'قيد المراجعة';
      case 'APPROVED': return 'معتمد';
      case 'REJECTED': return 'مرفوض';
      case 'BLOCKED': return 'محظور';
      case 'COMPLETED': return 'مكتمل';
      case 'CANCELLED': return 'ملغي';
      case 'DELETED': return 'محذوف';
      default: return status;
    }
  }

  /// Get priority display label in Arabic
  String get priorityLabel {
    switch (priority) {
      case 'URGENT': return 'عاجل';
      case 'HIGH': return 'عالي';
      case 'MEDIUM': return 'متوسط';
      case 'LOW': return 'منخفض';
      default: return priority;
    }
  }

  /// Get priority icon
  String get priorityIcon {
    switch (priority) {
      case 'URGENT': return '🔥';
      case 'HIGH': return '⚡';
      case 'MEDIUM': return '📌';
      case 'LOW': return '💤';
      default: return '📌';
    }
  }

  /// Get status color
  int get statusColorValue {
    switch (status) {
      case 'BACKLOG': return 0xFF9E9E9E; // Grey
      case 'TODO': return 0xFF2196F3; // Blue
      case 'IN_PROGRESS': return 0xFFFF9800; // Orange
      case 'PENDING_REVIEW': return 0xFF9C27B0; // Purple
      case 'IN_REVIEW': return 0xFF673AB7; // Deep Purple
      case 'APPROVED': return 0xFF4CAF50; // Green
      case 'REJECTED': return 0xFFF44336; // Red
      case 'BLOCKED': return 0xFFE91E63; // Pink
      case 'COMPLETED': return 0xFF4CAF50; // Green
      case 'CANCELLED': return 0xFF9E9E9E; // Grey
      default: return 0xFF9E9E9E;
    }
  }
}
