import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/app/task_flow_app.dart';
import 'package:task_flow/features/tasks/data/remote_task_repository.dart';
import 'package:task_flow/features/tasks/data/task_api_service.dart';
import 'package:task_flow/features/tasks/presentation/tasks_view_model.dart';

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
  for (final type in [
    DioExceptionType.connectionError,
    DioExceptionType.connectionTimeout,
    DioExceptionType.receiveTimeout,
    DioExceptionType.sendTimeout,
  ]) {
    test('Traduce $type y permite recuperar', () async {
      var fail = true;
      final dio = testDio(
        ApiAdapter((options) {
          if (fail) throw DioException(requestOptions: options, type: type);
          return jsonResponse([row]);
        }),
      );
      final repo = RemoteTaskRepository(TaskApiService(dio: dio));
      final vm = TasksViewModel(repo, userId: 2);
      await vm.loadTasks();
      expect(
        vm.errorMessage,
        type == DioExceptionType.connectionError
            ? 'Revisa tu conexión a internet.'
            : 'El servidor tardó demasiado.',
      );
      expect(vm.isLoading, false);
      fail = false;
      await vm.loadTasks();
      expect(vm.errorMessage, isNull);
      expect(vm.tasks.single.id, 21);
      vm.dispose();
      repo.dispose();
      dio.close();
    });
  }
  testWidgets('Red, HTTP y recuperación; Guardar no duplica POST', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var mode = 0;
    final gate = Completer<ResponseBody>();
    final adapter = ApiAdapter((options) {
      if (options.method == 'POST') return gate.future;
      if (mode == 0) {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        );
      }
      if (mode == 1) return jsonResponse({}, status: 404);
      return jsonResponse([row]);
    });
    final dio = testDio(adapter);
    addTearDown(() => dio.close());
    await tester.pumpWidget(
      TaskFlowApp(
        repositoryFactory: () => RemoteTaskRepository(TaskApiService(dio: dio)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Revisa tu conexión a internet.'), findsOneWidget);
    await expectLater(
      find.byType(TaskFlowApp),
      matchesGoldenFile('evidence/error_red.png'),
    );
    mode = 1;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('La API respondió con HTTP 404.'), findsOneWidget);
    await expectLater(
      find.byType(TaskFlowApp),
      matchesGoldenFile('evidence/error_http.png'),
    );
    mode = 2;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('Preparar informe'), findsOneWidget);
    await expectLater(
      find.byType(TaskFlowApp),
      matchesGoldenFile('evidence/recuperacion.png'),
    );
    await tester.tap(find.text('Nueva tarea'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Nueva tarea');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Guardar'))
          .onPressed,
      isNull,
    );
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(adapter.requests.where((r) => r.method == 'POST'), hasLength(1));
    gate.complete(jsonResponse({}, status: 503));
    await tester.pumpAndSettle();
    expect(find.text('La API respondió con HTTP 503.'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Guardar'))
          .onPressed,
      isNotNull,
    );
    expect(
      tester
          .widget<TextFormField>(find.byType(TextFormField).first)
          .controller!
          .text,
      'Nueva tarea',
    );
  });
}
