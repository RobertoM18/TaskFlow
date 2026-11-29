import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:task_flow/features/tasks/presentation/tasks_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:task_flow/app/task_flow_app.dart';
import 'package:task_flow/features/tasks/data/demo_tasks.dart';
import 'package:task_flow/features/tasks/presentation/task_list_view.dart';
import 'package:task_flow/features/tasks/presentation/task_detail_view.dart';
import 'package:task_flow/features/tasks/presentation/widgets/task_card.dart';

void main() {
  setUpAll(() async {
    final font = FontLoader('Roboto');
    font.addFont(
      Future.value(
        ByteData.sublistView(
          File('test/evidence/Roboto-Regular.ttf').readAsBytesSync(),
        ),
      ),
    );
    await font.load();
    final icons = FontLoader('MaterialIcons');
    icons.addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });
  testWidgets('Navega por id, comparte estado y admite rutas inválidas', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const TaskFlowApp(useLocalTasks: true));
    await tester.pumpAndSettle();
    expect(find.byType(TaskCard), findsNWidgets(5));
    await expectLater(
      find.byType(TaskFlowApp),
      matchesGoldenFile('evidence/listado.png'),
    );
    for (final task in demoTasks) {
      await tester.tap(find.text(task.title));
      await tester.pumpAndSettle();
      expect(
        GoRouterState.of(tester.element(find.byType(TaskDetailView))).uri.path,
        '/task/${task.id}',
      );
      expect(find.text(task.description), findsOneWidget);
      expect(find.text('Identificador: ${task.id}'), findsOneWidget);
      expect(find.text('Usuario: ${task.userId}'), findsOneWidget);
      if (task.id == 1) {
        await expectLater(
          find.byType(TaskFlowApp),
          matchesGoldenFile('evidence/detalle.png'),
        );
      }
      expect(find.text('Prioridad: ${task.priority}'), findsOneWidget);
      expect(
        find.text(
          task.isCompleted ? 'Estado: completada' : 'Estado: pendiente',
        ),
        findsOneWidget,
      );
      if (task.id == 2) {
        await tester.binding.handlePopRoute();
      } else {
        await tester.tap(find.text('Volver al listado'));
      }
      await tester.pumpAndSettle();
      expect(find.text('Mis tareas'), findsOneWidget);
    }
    await tester.tap(find.text('Agregar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Nueva tarea 6');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Pendientes: 5'), findsOneWidget);
    await tester.tap(find.text('Nueva tarea 6'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Marcar como completada'));
    await tester.pumpAndSettle();
    expect(find.text('Estado: completada'), findsOneWidget);
    await tester.tap(find.text('Marcar como pendiente'));
    await tester.pumpAndSettle();
    expect(find.text('Estado: pendiente'), findsOneWidget);
    await tester.tap(find.text('Volver al listado'));
    await tester.pumpAndSettle();
    expect(find.text('Pendientes: 5'), findsOneWidget);
    await tester.tap(find.text('Completar'));
    await tester.pumpAndSettle();
    expect(find.text('Pendientes: 4'), findsOneWidget);
    for (final id in ['3', '999', 'abc']) {
      GoRouter.of(tester.element(find.byType(TaskListView))).go('/task/$id');
      await tester.pumpAndSettle();
      expect(
        find.text(id == '3' ? 'Estado: completada' : 'Tarea no encontrada'),
        findsOneWidget,
      );
      await tester.tap(find.text('Volver al listado'));
      await tester.pumpAndSettle();
      expect(find.text('Mis tareas'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
  testWidgets('Comparte ViewModel y conserva el cambio al reabrir el detalle', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const TaskFlowApp(useLocalTasks: true));
    await tester.pumpAndSettle();
    final viewModel = tester
        .element(find.byType(TaskListView))
        .read<TasksViewModel>();
    final first = demoTasks.first;
    await tester.tap(find.text(first.title));
    await tester.pumpAndSettle();
    expect(
      tester.element(find.byType(TaskDetailView)).read<TasksViewModel>(),
      same(viewModel),
    );
    expect(find.text('Estado: pendiente'), findsOneWidget);
    await tester.tap(find.text('Marcar como completada'));
    await tester.pumpAndSettle();
    expect(find.text('Estado: completada'), findsOneWidget);
    expect(find.text('Marcar como pendiente'), findsOneWidget);
    await expectLater(
      find.byType(TaskFlowApp),
      matchesGoldenFile('evidence/detalle_completada.png'),
    );
    await tester.tap(find.text('Volver al listado'));
    await tester.pumpAndSettle();
    final card = find.byKey(ValueKey(first.id));
    expect(
      find.descendant(
        of: card,
        matching: find.byIcon(Icons.check_circle_rounded),
      ),
      findsOneWidget,
    );
    expect(find.text('Pendientes: 3'), findsOneWidget);
    await expectLater(
      find.byType(TaskFlowApp),
      matchesGoldenFile('evidence/listado_completada.png'),
    );
    await tester.tap(find.text(first.title));
    await tester.pumpAndSettle();
    expect(find.text('Estado: completada'), findsOneWidget);
    expect(find.text('Identificador: ${first.id}'), findsOneWidget);
    await tester.tap(find.text('Volver al listado'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(demoTasks[1].title));
    await tester.pumpAndSettle();
    expect(find.text('Identificador: ${demoTasks[1].id}'), findsOneWidget);
    expect(find.text('Estado: pendiente'), findsOneWidget);
    // Una nueva instancia de la app recupera los datos iniciales en memoria.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      const TaskFlowApp(initialLocation: '/task/1', useLocalTasks: true),
    );
    await tester.pumpAndSettle();
    expect(find.text('Estado: pendiente'), findsOneWidget);
    expect(
      tester.element(find.byType(TaskDetailView)).read<TasksViewModel>(),
      isNot(same(viewModel)),
    );
    expect(tester.takeException(), isNull);
  });
}
