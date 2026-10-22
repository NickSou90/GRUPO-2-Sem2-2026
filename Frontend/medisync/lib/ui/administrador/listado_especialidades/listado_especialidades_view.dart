import 'package:flutter/material.dart';

import '../../../domain/models/catalogos.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import '../componentes_admin/seccion_admin_view.dart';
import '../navegacion/seccion_admin.dart';

class ListadoEspecialidadesView extends StatefulWidget {
  const ListadoEspecialidadesView({super.key, this.especialidades = const []});
  final List<Especialidad> especialidades;

  @override
  State<ListadoEspecialidadesView> createState() =>
      _ListadoEspecialidadesViewState();
}

class _ListadoEspecialidadesViewState extends State<ListadoEspecialidadesView> {
  String _busqueda = '';
  bool? _filtroPase;
  final _cambiosPase = <int, bool>{};

  bool _requierePase(Especialidad especialidad) =>
      _cambiosPase[especialidad.id] ?? especialidad.requierePase;

  @override
  Widget build(BuildContext context) {
    final resultados = widget.especialidades
        .where(
          (especialidad) =>
              especialidad.nombre.toLowerCase().contains(
                _busqueda.trim().toLowerCase(),
              ) &&
              (_filtroPase == null ||
                  _requierePase(especialidad) == _filtroPase),
        )
        .toList();
    return SeccionAdminView(
      seccion: SeccionAdmin.listadoEspecialidades,
      contenido: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            decoration: const InputDecoration(
              labelText: 'Buscar por nombre',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (valor) => setState(() => _busqueda = valor),
          ),
          const SizedBox(height: AppTheme.espacioMd),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: 'todas',
            decoration: const InputDecoration(labelText: 'Pase médico previo'),
            items: const [
              DropdownMenuItem(value: 'todas', child: Text('Todas')),
              DropdownMenuItem(value: 'con', child: Text('Requiere pase')),
              DropdownMenuItem(value: 'sin', child: Text('No requiere pase')),
            ],
            onChanged: (valor) => setState(
              () => _filtroPase = valor == 'todas' ? null : valor == 'con',
            ),
          ),
          const SizedBox(height: AppTheme.espacioLg),
          if (resultados.isEmpty)
            Tarjeta(
              child: Text(
                widget.especialidades.isEmpty
                    ? 'No hay especialidades disponibles.'
                    : 'No hay especialidades que coincidan con la búsqueda.',
              ),
            ),
          for (final especialidad in resultados)
            Padding(
              padding: const EdgeInsets.only(bottom: AppTheme.espacioMd),
              child: Tarjeta(
                child: SwitchListTile(
                  title: Text(especialidad.nombre),
                  subtitle: Text(
                    '${especialidad.descripcion}\nRequiere pase médico previo (cambio solo en esta vista)',
                  ),
                  value: _requierePase(especialidad),
                  onChanged: (valor) =>
                      setState(() => _cambiosPase[especialidad.id] = valor),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
