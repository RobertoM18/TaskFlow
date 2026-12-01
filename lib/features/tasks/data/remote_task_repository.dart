import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../core/task_failure.dart';
import '../domain/task.dart';
import 'task_api_service.dart';
import 'task_repository.dart';

/// Escrituras HTTP simuladas; conserva los cambios hasta la próxima consulta.
class RemoteTaskRepository extends TaskRepository {
  RemoteTaskRepository(this._apiService);
  final TaskApiService _apiService;
  List<Task> _tasks = const [];
  bool _disposed = false;
  @override
  List<Task> get tasks => _tasks;
  @override
  bool get canCreateTasks => true;
  @override
  Future<List<Task>> getTasks() async {
    final loaded = await _request(_apiService.getTasks);
    if (!_disposed) {
      _tasks = List.unmodifiable(loaded);
      notifyListeners();
    }
    return List.unmodifiable(loaded);
  }

  @override
  Future<bool> setCompleted(int id, bool isCompleted) async {
    final index = _tasks.indexWhere((task) => task.id == id);
    if (index < 0 || _tasks[index].isCompleted == isCompleted) return false;
    await updateTask(_tasks[index].copyWith(isCompleted: isCompleted));
    return true;
  }

  @override
  Future<Task> createTask({
    String? title,
    required int userId,
    required String description,
    required String priority,
  }) async {
    final response = await _request(
      () => _apiService.createTask(title ?? 'Nueva tarea'),
    );
    if (_tasks.any((task) => task.id == response.id)) {
      throw StateError(
        'Identificador repetido por la API simulada. Recarga la lista.',
      );
    }
    final task = response.copyWith(
      description: description,
      priority: priority,
    );
    _publish([..._tasks, task]);
    return task;
  }

  Future<T> _request<T>(Future<T> Function() operation) async {
    try {
      return await operation();
    } on DioException catch (error) {
      debugPrint('Error HTTP: $error');
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout) {
        throw const TaskFailure('El servidor tardó demasiado.');
      }
      if (error.response?.statusCode != null) {
        throw TaskFailure(
          'La API respondió con HTTP ${error.response!.statusCode}.',
        );
      }
      throw const TaskFailure('Revisa tu conexión a internet.');
    } on FormatException catch (error) {
      debugPrint('Respuesta inválida: $error');
      throw const TaskFailure('La API devolvió datos inesperados.');
    }
  }

  void _publish(List<Task> tasks) {
    if (_disposed) return;
    _tasks = List.unmodifiable(tasks);
    notifyListeners();
  }

  @override
  Future<void> updateTask(Task task) async {
    await _request(() => _apiService.updateTask(task));
    _publish([
      for (final item in _tasks)
        if (item.id == task.id) task else item,
    ]);
  }

  @override
  Future<void> deleteTask(int id) async {
    await _request(() => _apiService.deleteTask(id));
    _publish(_tasks.where((task) => task.id != id).toList());
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
