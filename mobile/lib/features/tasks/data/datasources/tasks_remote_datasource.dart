import '../../../../core/network/api_client.dart';
import '../../domain/entities/task_entity.dart';

/// Remote data source for tasks API calls
class TasksRemoteDataSource {
  final ApiClient _apiClient;

  TasksRemoteDataSource(this._apiClient);

  /// Get all tasks assigned to current user
  Future<List<TaskEntity>> getMyTasks() async {
    try {
      final response = await _apiClient.getMyTasks();
      
      if (response.statusCode == 200) {
        final List<dynamic> data = response.data is List 
            ? response.data 
            : response.data['data'] ?? [];
        return data.map((json) => TaskEntity.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load tasks: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching tasks: $e');
    }
  }

  /// Get single task by ID
  Future<TaskEntity> getTaskById(String taskId) async {
    try {
      final response = await _apiClient.getTaskById(taskId);
      
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = response.data is Map<String, dynamic>
            ? response.data
            : response.data['data'];
        return TaskEntity.fromJson(data);
      } else {
        throw Exception('Failed to load task: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching task: $e');
    }
  }

  /// Update task status
  Future<TaskEntity> updateTaskStatus(String taskId, String newStatus) async {
    try {
      final response = await _apiClient.updateTask(taskId, {'status': newStatus});
      
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = response.data is Map<String, dynamic>
            ? response.data
            : response.data['data'];
        return TaskEntity.fromJson(data);
      } else {
        throw Exception('Failed to update task: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error updating task: $e');
    }
  }

  /// Update task progress (0.0 to 1.0)
  /// Note: Backend stores progress as 0-100, so we convert before sending
  Future<TaskEntity> updateTaskProgress(String taskId, double progress) async {
    try {
      // Convert from 0-1 (mobile) to 0-100 (backend)
      final backendProgress = (progress * 100).round();
      final response = await _apiClient.updateTaskProgress(
        taskId, 
        {'progress': backendProgress},
      );
      
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = response.data is Map<String, dynamic>
            ? response.data
            : response.data['data'];
        return TaskEntity.fromJson(data);
      } else {
        throw Exception('Failed to update progress: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error updating progress: $e');
    }
  }

  /// Add comment to task
  Future<void> addComment(String taskId, String content) async {
    try {
      final response = await _apiClient.addTaskComment(taskId, content);
      
      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception('Failed to add comment: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error adding comment: $e');
    }
  }

  /// Toggle checklist item completion status
  Future<void> toggleChecklistItem(String itemId, bool isCompleted) async {
    try {
      final response = await _apiClient.toggleChecklistItem(itemId, isCompleted);
      
      if (response.statusCode != 200) {
        throw Exception('Failed to toggle checklist item: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error toggling checklist item: $e');
    }
  }

  /// Add a new checklist to a task
  Future<void> addChecklist(String taskId, String title) async {
    try {
      final response = await _apiClient.addTaskChecklist(
        taskId, 
        {'title': title},
      );
      
      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception('Failed to add checklist: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error adding checklist: $e');
    }
  }
}
