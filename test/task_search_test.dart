import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:task_flow/features/tasks/domain/task.dart';
import 'package:task_flow/features/tasks/presentation/task_list_view.dart';
import 'package:task_flow/features/tasks/presentation/tasks_view_model.dart';

import 'fake_task_repository.dart';

Task task(int id, String title, bool completed, {int user = 1}) => Task(
  id: id,
  title: title,
  description: 'Descripción',
  priority: 'Alta',
  isCompleted: completed,
  userId: user,
);

void main() {
  setUpAll(() async {
    await (FontLoader('Roboto')..addFont(
          Future.value(
            ByteData.sublistView(
              File('test/evidence/Roboto-Regular.ttf').readAsBytesSync(),
            ),
          ),
        ))
        .load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  late FakeTaskRepository repository;
  late TasksViewModel model;
  setUp(() {
    repository = FakeTaskRepository([
      task(1, 'Estudiar Flutter', false),
      task(2, 'Practicar Flutter', true),
      task(3, 'Leer libro', false),
      task(4, 'Flutter ajeno', false, user: 2),
    ]);
    model = TasksViewModel(repository, userId: 1);
  });
  tearDown(() {
    model.dispose();
    repository.dispose();
  });

  testWidgets('evidencia con filtros activos y después de limpiar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: model,
        child: const MaterialApp(home: TaskListView()),
      ),
    );
    await tester.enterText(find.byType(TextField), 'FLUTTER');
    await tester.tap(find.byType(SwitchListTile));
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('evidence/filtros_activos.png'),
    );
    await tester.tap(find.text('Limpiar filtros'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('evidence/filtros_limpiados.png'),
    );
  });

  test('combina filtros, conserva datos y limpia sin consultas', () async {
    model.setQuery('  FLUTTER  ');
    expect(model.visibleTasks.map((t) => t.id), [1, 2]);
    model.setOnlyPending(true);
    expect(model.visibleTasks.map((t) => t.id), [1]);
    await model.toggleTask(1);
    expect(model.visibleTasks, isEmpty);
    expect(model.taskById(1), isNotNull);
    model.setQuery('inexistente');
    expect(model.visibleTasks, isEmpty);
    model.clearFilters();
    expect(model.visibleTasks.length, 3);
    expect(repository.tasks.length, 4);
    expect(repository.loadCalls, 0);
    model.setOnlyPending(true);
    expect(model.visibleTasks.map((t) => t.id), [3]);
  });

  testWidgets('texto estable, cero resultados y limpiar con texto grande', (
    tester,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: model,
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: const TaskListView(),
        ),
      ),
    );
    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'ZZZ');
    await tester.pump();
    expect(find.text('No hay resultados para estos filtros.'), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, 'ZZZ');
    expect(field.controller!.selection.baseOffset, 3);
    await tester.ensureVisible(find.byType(SwitchListTile));
    await tester.tap(find.byType(SwitchListTile));
    await tester.pump();
    expect(model.onlyPending, isTrue);
    await tester.ensureVisible(find.text('Limpiar filtros'));
    await tester.tap(find.text('Limpiar filtros'));
    await tester.pump();
    expect(field.controller!.text, isEmpty);
    expect(model.onlyPending, isFalse);
    expect(model.visibleTasks.length, 3);
    expect(find.text('No hay resultados para estos filtros.'), findsNothing);
    expect(repository.loadCalls, 0);
    expect(tester.takeException(), isNull);
  });
}
