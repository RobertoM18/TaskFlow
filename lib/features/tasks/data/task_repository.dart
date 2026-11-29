import 'package:flutter/foundation.dart';

import '../domain/task.dart';

/// Fuente de verdad observable; la presentación depende de este contrato.
abstract class TaskRepository extends ChangeNotifier {
  List<Task> get tasks;
  Future<List<Task>> getTasks();
  bool get canCreateTasks => true;
  Future<Task> createTask({
    String? title,
    required int userId,
    required String description,
    required String priority,
  });
  Future<bool> setCompleted(int id, bool isCompleted);
  Future<void> updateTask(Task task);
  Future<void> deleteTask(int id);
}
