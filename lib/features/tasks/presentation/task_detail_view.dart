import '../../../core/task_failure.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'tasks_view_model.dart';
import 'widgets/task_load_status.dart';
import '../domain/task.dart';

class TaskDetailView extends StatelessWidget {
  const TaskDetailView({super.key, required this.taskId});

  final int? taskId;

  Future<void> _update(BuildContext context, Task task) async {
    try {
      await context.read<TasksViewModel>().updateTask(task);
      if (context.mounted) _message(context, 'Tarea actualizada');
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

  void _message(BuildContext context, String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _edit(BuildContext context, Task task) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _EditTitleDialog(task: task),
    );
  }

  Future<void> _delete(BuildContext context, Task task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar tarea'),
        content: Text('¿Eliminar ${task.title}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (!context.mounted || confirmed != true) return;
    try {
      await context.read<TasksViewModel>().deleteTask(task.id);
      if (context.mounted) {
        _message(context, 'Tarea eliminada');
        _back(context);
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

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TasksViewModel>();
    final task = viewModel.taskById(taskId);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle de tarea'),
        leading: BackButton(onPressed: () => _back(context)),
      ),
      body: viewModel.isLoading || viewModel.errorMessage != null
          ? const TaskLoadStatus()
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (task == null)
                      const Text('Tarea no encontrada')
                    else ...[
                      Text(
                        task.title,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 16),
                      Text(task.description),
                      const SizedBox(height: 16),
                      Chip(label: Text('Prioridad: ${task.priority}')),
                      const SizedBox(height: 12),
                      Text(
                        task.isCompleted
                            ? 'Estado: completada'
                            : 'Estado: pendiente',
                      ),
                      const SizedBox(height: 8),
                      Text('Identificador: ${task.id}'),
                      Text('Usuario: ${task.userId}'),
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        onPressed: viewModel.isSaving
                            ? null
                            : () => _update(
                                context,
                                task.copyWith(isCompleted: !task.isCompleted),
                              ),
                        icon: Icon(
                          task.isCompleted
                              ? Icons.undo
                              : Icons.check_circle_outline,
                        ),
                        label: Text(
                          task.isCompleted
                              ? 'Marcar como pendiente'
                              : 'Marcar como completada',
                        ),
                      ),
                      ElevatedButton(
                        onPressed: viewModel.isSaving
                            ? null
                            : () => _edit(context, task),
                        child: const Text('Editar título'),
                      ),
                      OutlinedButton(
                        onPressed: viewModel.isSaving
                            ? null
                            : () => _delete(context, task),
                        child: const Text('Eliminar tarea'),
                      ),
                    ],
                    const SizedBox(height: 24),
                    FilledButton.tonalIcon(
                      onPressed: () => _back(context),
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('Volver al listado'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _EditTitleDialog extends StatefulWidget {
  const _EditTitleDialog({required this.task});
  final Task task;
  @override
  State<_EditTitleDialog> createState() => _EditTitleDialogState();
}

class _EditTitleDialogState extends State<_EditTitleDialog> {
  final _form = GlobalKey<FormState>();
  late final _controller = TextEditingController(text: widget.task.title);
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Editar título'),
    content: Form(
      key: _form,
      child: TextFormField(
        controller: _controller,
        decoration: const InputDecoration(labelText: 'Título'),
        validator: (value) => (value?.trim().length ?? 0) < 3
            ? 'El título debe tener al menos 3 caracteres.'
            : null,
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: context.watch<TasksViewModel>().isSaving
            ? null
            : () async {
                final vm = context.read<TasksViewModel>();
                if (vm.isSaving || !_form.currentState!.validate()) return;
                try {
                  await vm.updateTask(
                    widget.task.copyWith(title: _controller.text.trim()),
                  );
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Tarea actualizada')),
                  );
                  Navigator.pop(context);
                } catch (error) {
                  debugPrint('Error al editar: $error');
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        error is TaskFailure
                            ? error.message
                            : 'Ocurrió un problema inesperado.',
                      ),
                    ),
                  );
                }
              },
        child: const Text('Guardar'),
      ),
    ],
  );
}
