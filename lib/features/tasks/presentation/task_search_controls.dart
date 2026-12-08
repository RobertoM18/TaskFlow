import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'tasks_view_model.dart';

/// Búsqueda por título y filtro de estado. El controlador vive en un
/// StatefulWidget para que el texto y el foco se conserven cuando el
/// ViewModel notifica cambios.
class TaskSearchControls extends StatefulWidget {
  const TaskSearchControls({super.key});

  @override
  State<TaskSearchControls> createState() => _TaskSearchControlsState();
}

class _TaskSearchControlsState extends State<TaskSearchControls> {
  late final TextEditingController _search;

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(text: context.read<TasksViewModel>().query);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clear() {
    _search.clear();
    context.read<TasksViewModel>().clearFilters();
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<TasksViewModel>();
    final visible = model.visibleTasks.length;
    final total = model.tasks.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              labelText: 'Buscar por título',
              hintText: 'Escribe parte del título',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
            onChanged: context.read<TasksViewModel>().setQuery,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Solo pendientes'),
            secondary: const Icon(Icons.filter_alt_outlined),
            value: model.onlyPending,
            onChanged: context.read<TasksViewModel>().setOnlyPending,
          ),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              // liveRegion: los lectores de pantalla anuncian el nuevo conteo.
              Semantics(
                liveRegion: true,
                child: Text('Mostrando $visible de $total tareas'),
              ),
              TextButton.icon(
                onPressed: _clear,
                icon: const Icon(Icons.clear_all),
                label: const Text('Limpiar filtros'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
