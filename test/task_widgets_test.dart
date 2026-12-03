import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:task_flow/core/task_failure.dart';
import 'package:task_flow/features/tasks/presentation/task_form_screen.dart';
import 'package:task_flow/features/tasks/presentation/task_list_view.dart';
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

  Widget host(Widget screen) => ChangeNotifierProvider<TasksViewModel>.value(
    value: model,
    child: MaterialApp(home: screen),
  );

  testWidgets('formulario rechaza título vacío sin crear tareas', (
    tester,
  ) async {
    await tester.pumpWidget(host(const TaskFormScreen()));
    await tester.ensureVisible(find.text('Guardar'));
    await tester.tap(find.text('Guardar'));
    await tester.pump();
    expect(find.text('Escribe un título para tu tarea.'), findsOneWidget);
    expect(repository.createCalls, 0);
    expect(repository.tasks, isEmpty);
    expect(find.byType(TaskFormScreen), findsOneWidget);
  });

  testWidgets('lista muestra estado vacío sin consultar la API', (
    tester,
  ) async {
    await model.loadTasks();
    await tester.pumpWidget(host(const TaskListView()));
    expect(find.text('Todavía no hay tareas para mostrar.'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Reintentar'), findsNothing);
    expect(repository.loadCalls, 1);
  });

  testWidgets('lista muestra error y Reintentar recupera el estado vacío', (
    tester,
  ) async {
    repository.loadError = const TaskFailure('Revisa tu conexión a internet.');
    await model.loadTasks();
    await tester.pumpWidget(host(const TaskListView()));
    expect(find.text('Revisa tu conexión a internet.'), findsOneWidget);
    expect(find.text('Todavía no hay tareas para mostrar.'), findsNothing);
    repository.loadError = null;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(repository.loadCalls, 2);
    expect(find.text('Todavía no hay tareas para mostrar.'), findsOneWidget);
    expect(find.text('Reintentar'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
