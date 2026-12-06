import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:task_flow/app/task_flow_app.dart';
import 'package:task_flow/core/user_preferences.dart';

void main() {
  setUp(() {
    final previous = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = previous);
  });

  test('nombre inicial y recuperación con otra instancia', () async {
    final preferences = UserPreferences(SharedPreferencesAsync());
    expect(await preferences.readName(), 'Estudiante');
    await preferences.saveName('  Roberto Mero  ');
    expect(
      await SharedPreferencesAsync().getString('user_name'),
      'Roberto Mero',
    );
    expect(
      await UserPreferences(SharedPreferencesAsync()).readName(),
      'Roberto Mero',
    );
  });

  testWidgets('configuración valida, guarda y recupera al reconstruir la app', (
    tester,
  ) async {
    await tester.pumpWidget(const TaskFlowApp(useLocalTasks: true));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Configuración'));
    await tester.pumpAndSettle();
    expect(find.text('Estudiante'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), '   ');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Escribe tu nombre.'), findsOneWidget);
    expect(
      await UserPreferences(SharedPreferencesAsync()).readName(),
      'Estudiante',
    );
    await tester.enterText(find.byType(TextFormField), '  Roberto Mero  ');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Nombre guardado'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      const TaskFlowApp(useLocalTasks: true, initialLocation: '/settings'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Roberto Mero'), findsOneWidget);
  });
}
