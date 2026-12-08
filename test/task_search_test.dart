import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/app/task_flow_app.dart';
import 'package:task_flow/features/tasks/data/task_api_service.dart';
import 'package:task_flow/features/tasks/domain/task.dart';
import 'package:task_flow/features/tasks/presentation/tasks_view_model.dart';

import 'fake_task_repository.dart';

Task _task(int id, String title, {bool done = false, int? userId}) => Task(
  id: id,
  title: title,
  description: 'Descripción de $title',
  priority: 'Media',
  isCompleted: done,
  userId: userId ?? TaskApiService.userId,
);

List<Task> _sample() => [
  _task(1, 'Preparar informe de laboratorio'),
  _task(2, 'Estudiar para el examen', done: true),
  _task(3, 'Revisar INFORME final'),
  _task(4, 'Comprar materiales', done: true),
  _task(5, 'Tarea de otro usuario', userId: 99),
];

void main() {
  group('TasksViewModel: búsqueda y filtro', () {
    late FakeTaskRepository repository;
    late TasksViewModel model;

    setUp(() {
      repository = FakeTaskRepository(_sample());
      model = TasksViewModel(repository, userId: TaskApiService.userId);
    });
    tearDown(() {
      model.dispose();
      repository.dispose();
    });

    List<int> ids() => model.visibleTasks.map((task) => task.id).toList();

    test('sin filtros muestra todas las tareas del usuario', () {
      expect(ids(), [1, 2, 3, 4]);
      expect(model.hasActiveFilters, isFalse);
    });

    test('busca por título sin distinguir mayúsculas ni espacios', () {
      model.setQuery('  InFoRmE ');
      expect(ids(), [1, 3]);
    });

    test('solo pendientes oculta las completadas', () {
      model.setOnlyPending(true);
      expect(ids(), [1, 3]);
    });

    test('combina texto y solo pendientes', () {
      model.setQuery('a');
      model.setOnlyPending(true);
      expect(ids(), [1, 3]);
      model.setQuery('examen');
      expect(ids(), isEmpty);
    });

    test('cero resultados y Limpiar recupera la lista completa', () {
      var notifications = 0;
      model.addListener(() => notifications++);
      model.setQuery('no existe');
      model.setOnlyPending(true);
      expect(model.visibleTasks, isEmpty);
      model.clearFilters();
      expect(model.query, isEmpty);
      expect(model.onlyPending, isFalse);
      expect(ids(), [1, 2, 3, 4]);
      expect(notifications, 3);
    });

    test('filtrar no modifica la lista original ni consulta la API', () {
      model.setQuery('informe');
      model.setOnlyPending(true);
      expect(model.tasks, hasLength(4));
      expect(repository.tasks, hasLength(5));
      expect(repository.loadCalls, 0);
    });
  });

  group('Pantalla de lista con filtros', () {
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

    Future<void> pumpApp(WidgetTester tester, {double textScale = 1}) async {
      tester.view.physicalSize = const Size(1000, 1600);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        TaskFlowApp(repositoryFactory: () => FakeTaskRepository(_sample())),
      );
      await tester.pumpAndSettle();
    }

    Future<void> capture(WidgetTester tester, String name) => expectLater(
      find.byType(TaskFlowApp),
      matchesGoldenFile('evidence/busqueda_$name.png'),
    );

    Finder searchField() => find.widgetWithText(TextField, 'Buscar por título');

    Future<void> scrollToResults(WidgetTester tester) async {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -420));
      await tester.pumpAndSettle();
    }

    testWidgets('buscar, filtrar, cero resultados y limpiar', (tester) async {
      await pumpApp(tester);
      expect(find.text('Mostrando 4 de 4 tareas'), findsOneWidget);

      await tester.enterText(searchField(), 'INFORME');
      await tester.pumpAndSettle();
      expect(find.text('Mostrando 2 de 4 tareas'), findsOneWidget);
      expect(find.text('Comprar materiales'), findsNothing);

      await tester.tap(find.text('Solo pendientes'));
      await tester.pumpAndSettle();
      // El texto escrito se conserva tras la notificación del ViewModel.
      expect(find.text('INFORME'), findsOneWidget);
      await scrollToResults(tester);
      await capture(tester, 'filtros_activos');

      await tester.enterText(searchField(), 'examen');
      await tester.pumpAndSettle();
      expect(
        find.text('No hay resultados para estos filtros.'),
        findsOneWidget,
      );
      await capture(tester, 'sin_resultados');

      await tester.tap(find.text('Limpiar filtros'));
      await tester.pumpAndSettle();
      expect(find.text('examen'), findsNothing);
      expect(find.text('Mostrando 4 de 4 tareas'), findsOneWidget);
      final tile = tester.widget<SwitchListTile>(find.byType(SwitchListTile));
      expect(tile.value, isFalse);
      await scrollToResults(tester);
      expect(find.text('Comprar materiales'), findsOneWidget);
      await capture(tester, 'filtros_limpios');
    });

    testWidgets('texto grande sin desbordes y etiquetas accesibles', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpApp(tester, textScale: 2);
      expect(tester.takeException(), isNull);
      expect(find.byTooltip('Actualizar tareas'), findsOneWidget);
      expect(find.byTooltip('Configuración'), findsOneWidget);
      expect(find.text('Buscar por título'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Limpiar filtros'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Limpiar filtros'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byTooltip('Ver detalle de Comprar materiales'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.bySemanticsLabel(RegExp('Completada')), findsWidgets);
      expect(tester.takeException(), isNull);
      await capture(tester, 'texto_grande');
      semantics.dispose();
    });
  });
}
