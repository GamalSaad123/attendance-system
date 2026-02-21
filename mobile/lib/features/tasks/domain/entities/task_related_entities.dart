/// User Summary - lightweight user info returned with tasks
class TaskUserSummary {
  final String id;
  final String? firstName;
  final String? lastName;
  final String? avatar;
  final String? email;

  const TaskUserSummary({
    required this.id,
    this.firstName,
    this.lastName,
    this.avatar,
    this.email,
  });

  factory TaskUserSummary.fromJson(Map<String, dynamic> json) {
    return TaskUserSummary(
      id: json['id'] ?? '',
      firstName: json['firstName'],
      lastName: json['lastName'],
      avatar: json['avatar'],
      email: json['email'],
    );
  }

  /// Get full name
  String get fullName {
    if (firstName == null && lastName == null) return '';
    return '${firstName ?? ''} ${lastName ?? ''}'.trim();
  }

  /// Check if has avatar
  bool get hasAvatar => avatar != null && avatar!.isNotEmpty;
}

/// Comment Entity - represents a comment on a task
class TaskCommentEntity {
  final String id;
  final String taskId;
  final String authorId;
  final TaskUserSummary? author;
  final String content;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const TaskCommentEntity({
    required this.id,
    required this.taskId,
    required this.authorId,
    this.author,
    required this.content,
    required this.createdAt,
    this.updatedAt,
  });

  factory TaskCommentEntity.fromJson(Map<String, dynamic> json) {
    return TaskCommentEntity(
      id: json['id'] ?? '',
      taskId: json['taskId'] ?? '',
      authorId: json['authorId'] ?? json['userId'] ?? '',
      author: json['author'] != null 
          ? TaskUserSummary.fromJson(json['author']) 
          : null,
      content: json['content'] ?? '',
      createdAt: json['createdAt'] != null 
          ? DateTime.parse(json['createdAt']) 
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null 
          ? DateTime.parse(json['updatedAt']) 
          : null,
    );
  }

  /// Get author name for display
  String get authorName => author?.fullName ?? 'مستخدم';

  /// Get author avatar URL
  String? get authorAvatar => author?.avatar;
}

/// Attachment Entity - represents a file attached to a task
class TaskAttachmentEntity {
  final String id;
  final String taskId;
  final String fileName;
  final String? fileUrl;
  final int? fileSize;
  final String? mimeType;
  final String uploadedById;
  final TaskUserSummary? uploadedBy;
  final DateTime createdAt;

  const TaskAttachmentEntity({
    required this.id,
    required this.taskId,
    required this.fileName,
    this.fileUrl,
    this.fileSize,
    this.mimeType,
    required this.uploadedById,
    this.uploadedBy,
    required this.createdAt,
  });

  factory TaskAttachmentEntity.fromJson(Map<String, dynamic> json) {
    return TaskAttachmentEntity(
      id: json['id'] ?? '',
      taskId: json['taskId'] ?? '',
      fileName: json['fileName'] ?? json['name'] ?? '',
      fileUrl: json['fileUrl'] ?? json['url'],
      fileSize: json['fileSize'] ?? json['size'],
      mimeType: json['mimeType'] ?? json['type'],
      uploadedById: json['uploadedById'] ?? '',
      uploadedBy: json['uploadedBy'] != null 
          ? TaskUserSummary.fromJson(json['uploadedBy']) 
          : null,
      createdAt: json['createdAt'] != null 
          ? DateTime.parse(json['createdAt']) 
          : DateTime.now(),
    );
  }

  /// Get file size formatted (KB, MB, etc.)
  String get formattedSize {
    if (fileSize == null) return '';
    if (fileSize! < 1024) return '$fileSize B';
    if (fileSize! < 1024 * 1024) return '${(fileSize! / 1024).toStringAsFixed(1)} KB';
    return '${(fileSize! / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  /// Check if this is an image
  bool get isImage => mimeType?.startsWith('image/') ?? 
      fileName.toLowerCase().endsWith('.jpg') ||
      fileName.toLowerCase().endsWith('.jpeg') ||
      fileName.toLowerCase().endsWith('.png') ||
      fileName.toLowerCase().endsWith('.gif');
}

/// Time Log Entity - represents logged work time on a task
class TaskTimeLogEntity {
  final String id;
  final String taskId;
  final String userId;
  final TaskUserSummary? user;
  final DateTime startTime;
  final DateTime? endTime;
  final int? duration; // in minutes
  final String? description;
  final DateTime createdAt;

  const TaskTimeLogEntity({
    required this.id,
    required this.taskId,
    required this.userId,
    this.user,
    required this.startTime,
    this.endTime,
    this.duration,
    this.description,
    required this.createdAt,
  });

  factory TaskTimeLogEntity.fromJson(Map<String, dynamic> json) {
    return TaskTimeLogEntity(
      id: json['id'] ?? '',
      taskId: json['taskId'] ?? '',
      userId: json['userId'] ?? '',
      user: json['user'] != null 
          ? TaskUserSummary.fromJson(json['user']) 
          : null,
      startTime: json['startTime'] != null 
          ? DateTime.parse(json['startTime']) 
          : DateTime.now(),
      endTime: json['endTime'] != null 
          ? DateTime.parse(json['endTime']) 
          : null,
      duration: json['duration'],
      description: json['description'],
      createdAt: json['createdAt'] != null 
          ? DateTime.parse(json['createdAt']) 
          : DateTime.now(),
    );
  }

  /// Get formatted duration
  String get formattedDuration {
    final mins = duration ?? _calculateDuration();
    if (mins < 60) return '$mins دقيقة';
    final hours = mins ~/ 60;
    final remainingMins = mins % 60;
    if (remainingMins == 0) return '$hours ساعة';
    return '$hours ساعة و $remainingMins دقيقة';
  }

  int _calculateDuration() {
    if (endTime == null) return 0;
    return endTime!.difference(startTime).inMinutes;
  }
}
