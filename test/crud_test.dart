import 'package:task_flow/core/task_failure.dart';

import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/app/task_flow_app.dart';
import 'package:task_flow/features/tasks/data/remote_task_repository.dart';
import 'package:task_flow/features/tasks/data/task_api_service.dart';

import 'support/api_adapter.dart';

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
  const row = {
    'id': 21,
    'userId': 2,
    'title': 'Preparar informe',
    'completed': false,
  };

  test(
    'POST, PATCH y DELETE publican solo tras éxito; fallos conservan caché',
    () async {
      var fail = false;
      Completer<ResponseBody>? pending;
      final adapter = ApiAdapter((request) {
        if (fail) return jsonResponse({}, status: 503);
        if (pending != null) return pending.future;
        if (request.method == 'GET') return jsonResponse([row]);
        if (request.method == 'POST') {
          return jsonResponse({
            ...row,
            'id': 201,
            'title': 'Nueva tarea',
          }, status: 201);
        }
        return jsonResponse({});
      });
      final dio = testDio(adapter);
      final repository = RemoteTaskRepository(TaskApiService(dio: dio));
      addTearDown(repository.dispose);
      addTearDown(() => dio.close());
      await repository.getTasks();
      final created = await repository.createTask(
        title: 'Nueva tarea',
        userId: 2,
        description: 'Local',
        priority: 'Alta',
      );
      expect(created.description, 'Local');
      expect(adapter.requests.last.data, {
        'title': 'Nueva tarea',
        'completed': false,
        'userId': 2,
      });
      expect(repository.tasks, hasLength(2));
      await expectLater(
        repository.createTask(
          title: 'Otra tarea',
          userId: 2,
          description: '',
          priority: 'Media',
        ),
        throwsStateError,
      );
      final edited = repository.tasks.first.copyWith(title: 'Informe editado');
      pending = Completer<ResponseBody>();
      final updating = repository.updateTask(edited);
      expect(repository.tasks.first.title, row['title']);
      pending.complete(jsonResponse({}));
      await updating;
      pending = null;
      expect(repository.tasks.first.title, 'Informe editado');
      expect(adapter.requests.last.method, 'PATCH');
      expect(adapter.requests.last.path, '/todos/21');
      expect(adapter.requests.last.data, {
        'title': 'Informe editado',
        'completed': false,
      });
      fail = true;
      await expectLater(
        repository.updateTask(edited.copyWith(title: 'No guardar')),
        throwsA(isA<TaskFailure>()),
      );
      await expectLater(repository.deleteTask(21), throwsA(isA<TaskFailure>()));
      await expectLater(
        repository.createTask(
          title: 'Fallida',
          userId: 2,
          description: '',
          priority: 'Media',
        ),
        throwsA(isA<TaskFailure>()),
      );
      expect(repository.tasks.first.title, 'Informe editado');
      expect(repository.tasks, hasLength(2));
      fail = false;
      await repository.deleteTask(21);
      expect(adapter.requests.last.method, 'DELETE');
      expect(repository.tasks.single.id, 201);
      await repository.getTasks();
      expect(repository.tasks.single.title, row['title']);
    },
  );

  testWidgets('CRUD visible, validación, cancelación y errores sin éxito', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var fail = false;
    final adapter = ApiAdapter((request) {
      if (fail) return jsonResponse({}, status: 503);
      if (request.method == 'GET') return jsonResponse([row]);
      if (request.method == 'POST') {
        return jsonResponse({
          ...row,
          'id': 201,
          'title': (request.data as Map)['title'],
        }, status: 201);
      }
      return jsonResponse({});
    });
    final dio = testDio(adapter);
    addTearDown(() => dio.close());
    await tester.pumpWidget(
      TaskFlowApp(
        repositoryFactory: () => RemoteTaskRepository(TaskApiService(dio: dio)),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> capture(String name) => expectLater(
      find.byType(TaskFlowApp),
      matchesGoldenFile('evidence/crud_$name.png'),
    );
    Future<void> tap(String label) async {
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    await capture('crear_antes');
    await tap('Nueva tarea');
    await tester.enterText(
      find.byType(TextFormField).first,
      'Nueva tarea HTTP',
    );
    await tap('Guardar');
    expect(find.text('Tarea creada'), findsOneWidget);
    expect(find.text('Nueva tarea HTTP'), findsOneWidget);
    await capture('crear_despues');
    await tap('Preparar informe');
    await capture('editar_antes');
    await tap('Editar título');
    await tester.enterText(find.byType(TextFormField), 'ab');
    await tap('Guardar');
    expect(
      find.text('El título debe tener al menos 3 caracteres.'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextFormField), 'Informe actualizado');
    await tap('Guardar');
    expect(find.text('Informe actualizado'), findsOneWidget);
    await capture('editar_despues');
    await tap('Eliminar tarea');
    await capture('eliminar_antes');
    final count = adapter.requests.length;
    await tap('Cancelar');
    expect(adapter.requests, hasLength(count));
    // Vaciar avisos anteriores para comprobar que los fallos no anuncian éxito.
    ScaffoldMessenger.of(tester.element(find.byType(Scaffold).last))
        .clearSnackBars();
    await tester.pumpAndSettle();
    fail = true;
    await tap('Editar título');
    await tester.enterText(find.byType(TextFormField), 'Cambio fallido');
    await tap('Guardar');
    expect(find.text('La API respondió con HTTP 503.'), findsOneWidget);
    expect(find.text('Tarea actualizada'), findsNothing);
    expect(find.text('Informe actualizado'), findsOneWidget);
    await tap('Cancelar');
    await tap('Eliminar tarea');
    await tap('Eliminar');
    expect(find.text('Informe actualizado'), findsOneWidget);
    expect(find.text('Tarea eliminada'), findsNothing);
    fail = false;
    await tap('Eliminar tarea');
    await tap('Eliminar');
    expect(find.text('Mis tareas'), findsOneWidget);
    expect(find.text('Informe actualizado'), findsNothing);
    await capture('eliminar_despues');
    fail = true;
    await tap('Nueva tarea');
    await tester.enterText(
      find.byType(TextFormField).first,
      'Creación fallida',
    );
    await tap('Guardar');
    expect(find.text('Creación fallida'), findsOneWidget);
    expect(find.text('Tarea creada'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
