import '../domain/task.dart';
import 'task_repository.dart';
import 'task_service.dart';

class LocalTaskRepository extends TaskRepository {
  LocalTaskRepository(this._service)
    : _tasks = List.unmodifiable(_service.readTasks().map(Task.fromJson));

  final TaskService _service;
  List<Task> _tasks;

  @override
  List<Task> get tasks => _tasks;

  @override
  Future<List<Task>> getTasks() async => _tasks;

  void _save(List<Task> updated) {
    // Publicar solo después de guardar: un fallo no modifica el estado visible.
    _service.writeTasks(updated.map((task) => task.toJson()).toList());
    _tasks = List.unmodifiable(updated);
    notifyListeners();
  }

  @override
  Future<Task> createTask({
    String? title,
    required int userId,
    required String description,
    required String priority,
  }) async {
    final id =
        _tasks.fold<int>(0, (max, task) => task.id > max ? task.id : max) + 1;
    final task = Task.fromJson({
      'id': id,
      'title': title ?? 'Nueva tarea $id',
      'description': description,
      'priority': priority,
      'isCompleted': false,
      'userId': userId,
    });
    _save([..._tasks, task]);
    return task;
  }

  @override
  Future<bool> setCompleted(int id, bool isCompleted) async {
    final index = _tasks.indexWhere((task) => task.id == id);
    if (index < 0 || _tasks[index].isCompleted == isCompleted) return false;
    final updated = List<Task>.of(_tasks);
    updated[index] = updated[index].copyWith(isCompleted: isCompleted);
    _save(updated);
    return true;
  }

  @override
  Future<void> updateTask(Task task) async {
    _save([
      for (final item in _tasks)
        if (item.id == task.id) task else item,
    ]);
  }

  @override
  Future<void> deleteTask(int id) async {
    _save(_tasks.where((task) => task.id != id).toList());
  }
}
