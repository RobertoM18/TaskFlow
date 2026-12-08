import '../../../core/task_failure.dart';

import 'package:flutter/foundation.dart';

import '../data/task_repository.dart';
import '../domain/task.dart';

/// Estado y acciones compartidos por listado y detalle; no construye widgets.
class TasksViewModel extends ChangeNotifier {
  TasksViewModel(this._repository, {required this.userId}) {
    _repository.addListener(_onTasksChanged);
  }

  final TaskRepository _repository;
  final int userId;
  static const dailyGoal = 5;
  bool _isLoading = false;
  bool _isSaving = false;
  bool get isSaving => _isSaving;
  bool _disposed = false;
  String? _errorMessage;
  bool get isLoading => _isLoading;
  bool get isEmpty => !isLoading && errorMessage == null && tasks.isEmpty;
  String? get errorMessage => _errorMessage;
  bool get canCreateTasks =>
      _repository.canCreateTasks && !isLoading && !isSaving;

  Future<void> loadTasks() async {
    if (_isLoading || _isSaving || _disposed) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _repository.getTasks();
    } on TaskFailure catch (failure) {
      if (!_disposed) _errorMessage = failure.message;
    } catch (error) {
      if (!_disposed) {
        _errorMessage = 'Ocurrió un problema inesperado.';
        debugPrint('Error al cargar tareas: $error');
      }
    } finally {
      if (!_disposed) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  List<Task> get tasks => List.unmodifiable(
    _repository.tasks.where((task) => task.userId == userId),
  );
  int get pendingTasks => tasks.where((task) => !task.isCompleted).length;
  int get completedTasks =>
      tasks.where((task) => task.isCompleted).length.clamp(0, dailyGoal);
  String get statusMessage => pendingTasks == 0
      ? '¡Excelente! No tienes tareas pendientes.'
      : '¡Sigue adelante, tú puedes!';

  // Búsqueda y filtro: solo cambian qué se muestra, nunca el Repository.
  String query = '';
  bool onlyPending = false;

  bool get hasActiveFilters => query.trim().isNotEmpty || onlyPending;

  /// Lista derivada de [tasks]; la lista original no se modifica.
  List<Task> get visibleTasks {
    final text = query.trim().toLowerCase();
    return tasks.where((task) {
      final matchesText = task.title.toLowerCase().contains(text);
      final matchesState = !onlyPending || !task.isCompleted;
      return matchesText && matchesState;
    }).toList();
  }

  void setQuery(String value) {
    query = value;
    notifyListeners();
  }

  void setOnlyPending(bool value) {
    onlyPending = value;
    notifyListeners();
  }

  void clearFilters() {
    query = '';
    onlyPending = false;
    notifyListeners();
  }

  Task? taskById(int? id) {
    for (final task in tasks) {
      if (task.id == id) return task;
    }
    return null;
  }

  Future<void> addTask() async {
    if (!canCreateTasks) return;
    await _mutate(() async {
      await _repository.createTask(
        userId: userId,
        description: 'Tarea agregada desde TaskFlow.',
        priority: 'Media',
      );
    });
  }

  Future<bool> completeNextTask() async {
    for (final task in tasks) {
      if (!task.isCompleted) {
        await updateTask(task.copyWith(isCompleted: true));
        return true;
      }
    }
    return false;
  }

  Future<bool> toggleTask(int id) async {
    final task = taskById(id);
    if (task == null) return false;
    await updateTask(task.copyWith(isCompleted: !task.isCompleted));
    return true;
  }

  Future<void> createTask(
    String title,
    String description,
    String priority,
  ) async {
    await _mutate(() async {
      await _repository.createTask(
        title: title,
        userId: userId,
        description: description,
        priority: priority,
      );
    });
  }

  Future<void> updateTask(Task task) =>
      _mutate(() => _repository.updateTask(task));
  Future<void> deleteTask(int id) => _mutate(() => _repository.deleteTask(id));

  Future<void> _mutate(Future<void> Function() operation) async {
    if (_isSaving || _isLoading || _disposed) {
      throw StateError('Operación en curso');
    }
    _isSaving = true;
    notifyListeners();
    try {
      await operation();
    } finally {
      _isSaving = false;
      if (!_disposed) notifyListeners();
    }
  }

  void _onTasksChanged() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _repository.removeListener(_onTasksChanged);
    super.dispose();
  }
}
