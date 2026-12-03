import 'package:task_flow/features/tasks/data/task_repository.dart';
import 'package:task_flow/features/tasks/domain/task.dart';

/// Datos controlados en memoria: nunca crea clientes HTTP.
class FakeTaskRepository extends TaskRepository {
  FakeTaskRepository(List<Task> items) : _items = List.of(items);

  final List<Task> _items;
  Object? loadError;
  int loadCalls = 0;
  int createCalls = 0;

  @override
  List<Task> get tasks => List.unmodifiable(_items);

  @override
  Future<List<Task>> getTasks() async {
    loadCalls++;
    final error = loadError;
    if (error != null) throw error;
    return List.of(_items);
  }

  @override
  Future<Task> createTask({
    String? title,
    required int userId,
    required String description,
    required String priority,
  }) async {
    createCalls++;
    final id =
        _items.fold<int>(0, (max, task) => task.id > max ? task.id : max) + 1;
    final task = Task(
      id: id,
      title: title ?? 'Nueva tarea $id',
      description: description,
      priority: priority,
      isCompleted: false,
      userId: userId,
    );
    _items.add(task);
    notifyListeners();
    return task;
  }

  @override
  Future<bool> setCompleted(int id, bool isCompleted) async {
    final index = _items.indexWhere((task) => task.id == id);
    if (index < 0) return false;
    await updateTask(_items[index].copyWith(isCompleted: isCompleted));
    return true;
  }

  @override
  Future<void> updateTask(Task task) async {
    final index = _items.indexWhere((item) => item.id == task.id);
    if (index < 0) throw StateError('Tarea no encontrada');
    _items[index] = task;
    notifyListeners();
  }

  @override
  Future<void> deleteTask(int id) async {
    _items.removeWhere((task) => task.id == id);
    notifyListeners();
  }
}
