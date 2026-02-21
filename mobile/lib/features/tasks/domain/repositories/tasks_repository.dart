import '../entities/task_entity.dart';

/// Abstract repository for tasks
abstract class TasksRepository {
  /// Get all tasks assigned to the current user
  Future<List<TaskEntity>> getMyTasks();

  /// Get a single task by ID
  Future<TaskEntity> getTaskById(String taskId);

  /// Update task status
  Future<TaskEntity> updateTaskStatus(String taskId, String newStatus);

  /// Update task progress (0.0 to 1.0)
  Future<TaskEntity> updateTaskProgress(String taskId, double progress);

  /// Add a comment to a task
  Future<void> addComment(String taskId, String content);

  /// Toggle a checklist item's completion status
  Future<void> toggleChecklistItem(String itemId, bool isCompleted);

  /// Add a new checklist to a task
  Future<void> addChecklist(String taskId, String title);
}
