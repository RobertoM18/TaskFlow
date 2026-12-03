import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/features/tasks/domain/task.dart';

void main() {
  test('convierte completed y completa campos ausentes del JSON remoto', () {
    final task = Task.fromJson({
      'id': 7,
      'title': 'Preparar demo',
      'completed': true,
      'userId': 1,
    });
    expect(task.id, 7);
    expect(task.title, 'Preparar demo');
    expect(task.isCompleted, isTrue);
    expect(task.userId, 1);
    expect(task.description, 'Sin descripción (API)');
    expect(task.priority, 'Sin prioridad (API)');
  });
}
