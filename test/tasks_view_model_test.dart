import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/core/task_failure.dart';
import 'package:task_flow/features/tasks/presentation/tasks_view_model.dart';

import 'fake_task_repository.dart';

void main() {
  late FakeTaskRepository repository;
  late TasksViewModel model;

  setUp(() {
    repository = FakeTaskRepository([]);
    model = TasksViewModel(repository, userId: 1);
  });
  tearDown(() {
    model.dispose();
    repository.dispose();
  });

  test('lista vacía después de cargar cero tareas', () async {
    final loadingStates = <bool>[];
    model.addListener(() => loadingStates.add(model.isLoading));
    await model.loadTasks();
    expect(loadingStates, [true, false]);
    expect(repository.loadCalls, 1);
    expect(model.tasks, isEmpty);
    expect(model.isEmpty, isTrue);
    expect(model.errorMessage, isNull);
    expect(model.isLoading, isFalse);
  });

  test('un fallo libera la carga y permite recuperarse', () async {
    repository.loadError = const TaskFailure('Revisa tu conexión a internet.');
    await model.loadTasks();
    expect(model.errorMessage, 'Revisa tu conexión a internet.');
    expect(model.isLoading, isFalse);
    expect(model.isEmpty, isFalse);

    repository.loadError = null;
    await model.loadTasks();
    expect(repository.loadCalls, 2);
    expect(model.errorMessage, isNull);
    expect(model.isEmpty, isTrue);
  });
}
