import '../../../core/task_failure.dart';
import '../domain/task_draft.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../domain/task.dart';
import 'tasks_view_model.dart';
import 'task_search_controls.dart';
import 'widgets/task_card.dart';
import 'widgets/task_load_status.dart';

class TaskListView extends StatelessWidget {
  const TaskListView({super.key});
  static const studentName = 'Roberto Mero';
  static const courseName = 'Desarrollo de aplicaciones móviles';
  static const motivationalMessage =
      '¡Sigue así! Cada tarea completada te acerca más a tu objetivo.';

  Future<void> _addTask(BuildContext context) async {
    final draft = await context.push<TaskDraft>('/new');
    if (!context.mounted || draft == null) return;
    _message(context, 'Tarea creada');
  }

  void _message(BuildContext context, String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _completeTask(BuildContext context) async {
    try {
      final changed = await context.read<TasksViewModel>().completeNextTask();
      if (context.mounted && changed) {
        _message(context, '¡Tarea completada con éxito!');
      }
    } catch (error) {
      debugPrint('Error al guardar: $error');
      if (context.mounted) {
        _message(
          context,
          error is TaskFailure
              ? error.message
              : 'Ocurrió un problema inesperado.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TasksViewModel>();
    final visibleTasks = viewModel.visibleTasks;
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: viewModel.canCreateTasks ? () => _addTask(context) : null,
        icon: const Icon(Icons.add),
        label: const Text('Nueva tarea'),
      ),
      // APPBAR CORREGIDO SEGÚN EL DOCENTE
      appBar: AppBar(
        title: const Text(
          'Mis tareas',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Actualizar tareas',
            onPressed: viewModel.isLoading || viewModel.isSaving
                ? null
                : () => context.read<TasksViewModel>().loadTasks(),
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Configuración',
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.settings),
          ),
        ],
      ),

      body:
          viewModel.isLoading ||
              viewModel.errorMessage != null ||
              viewModel.isEmpty
          ? const TaskLoadStatus()
          : SafeArea(
              child: RefreshIndicator(
                onRefresh: () => context.read<TasksViewModel>().loadTasks(),
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Column(
                        children: [
                          // PANEL DE BIENVENIDA
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Ícono centrado
                                Center(
                                  child: Container(
                                    width: 76,
                                    height: 76,
                                    decoration: BoxDecoration(
                                      color: Colors.indigo.shade50,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.indigo.withValues(
                                            alpha: 0.15,
                                          ),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.fact_check_rounded,
                                      size: 42,
                                      color: Colors.indigo,
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 12),

                                // Saludo
                                Text(
                                  '¡Hola, $studentName!',
                                  style: Theme.of(context).textTheme.titleLarge
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),

                                const SizedBox(height: 5),

                                Text('Bienvenido/a a $courseName.'),

                                const SizedBox(height: 5),

                                Text(
                                  motivationalMessage,
                                  style: const TextStyle(
                                    color: Colors.indigo,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),

                                const SizedBox(height: 12),

                                // CONTADORES
                                Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.pending_actions_rounded,
                                          color: Colors.indigo,
                                        ),

                                        const SizedBox(width: 12),

                                        Expanded(
                                          child: Text(
                                            'Pendientes: ${viewModel.pendingTasks}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),

                                        Flexible(
                                          child: Text(
                                            'Hoy: ${viewModel.completedTasks}/${TasksViewModel.dailyGoal}',
                                            style: const TextStyle(
                                              color: Colors.indigo,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 10),

                                // BOTONES
                                Row(
                                  children: [
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        onPressed: viewModel.canCreateTasks
                                            ? () => _addTask(context)
                                            : null,
                                        icon: const Icon(Icons.add),
                                        label: const Text('Agregar'),
                                      ),
                                    ),

                                    const SizedBox(width: 8),

                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed:
                                            viewModel.pendingTasks > 0 &&
                                                !viewModel.isSaving
                                            ? () => _completeTask(context)
                                            : null,
                                        icon: const Icon(Icons.check),
                                        label: const Text('Completar'),
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 6),

                                Center(
                                  child: Text(
                                    viewModel.canCreateTasks
                                        ? viewModel.statusMessage
                                        : 'Usuario ${viewModel.userId} · Cambios de estado solo en esta sesión',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // TÍTULO DEL LISTADO
                          const Padding(
                            padding: EdgeInsets.fromLTRB(16, 8, 16, 8),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Listado de tareas',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),

                          const TaskSearchControls(),
                        ],
                      ),
                    ),
                    if (visibleTasks.isEmpty)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Semantics(
                            liveRegion: true,
                            child: const Text(
                              'No hay resultados para estos filtros.',
                            ),
                          ),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                        sliver: SliverList.builder(
                          itemCount: visibleTasks.length,
                          itemBuilder: (context, index) {
                            final Task task = visibleTasks[index];

                            return TaskCard(
                              key: ValueKey(task.id),
                              task: task,
                              onTap: () => context.push('/task/${task.id}'),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}
