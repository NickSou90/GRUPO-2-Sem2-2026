import 'package:flutter/material.dart';

import '../../../domain/models/catalogos.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import '../componentes_admin/seccion_admin_view.dart';
import '../navegacion/seccion_admin.dart';

class ListadoConsultoriosView extends StatefulWidget {
  const ListadoConsultoriosView({super.key, this.consultorios = const []});
  final List<Consultorio> consultorios;

  @override
  State<ListadoConsultoriosView> createState() =>
      _ListadoConsultoriosViewState();
}

class _ListadoConsultoriosViewState extends State<ListadoConsultoriosView> {
  String _busqueda = '';
  int? _piso;

  @override
  Widget build(BuildContext context) {
    final pisos = widget.consultorios.map((item) => item.piso).toSet().toList()
      ..sort();
    final resultados = widget.consultorios
        .where(
          (consultorio) =>
              consultorio.numero.toString().contains(_busqueda.trim()) &&
              (_piso == null || consultorio.piso == _piso),
        )
        .toList();
    return SeccionAdminView(
      seccion: SeccionAdmin.listadoConsultorios,
      contenido: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            decoration: const InputDecoration(
              labelText: 'Buscar por número',
              prefixIcon: Icon(Icons.search),
            ),
            keyboardType: TextInputType.number,
            onChanged: (valor) => setState(() => _busqueda = valor),
          ),
          const SizedBox(height: AppTheme.espacioMd),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: 'todos',
            decoration: const InputDecoration(labelText: 'Piso'),
            items: [
              const DropdownMenuItem(
                value: 'todos',
                child: Text('Todos los pisos'),
              ),
              for (final piso in pisos)
                DropdownMenuItem(value: '$piso', child: Text('Piso $piso')),
            ],
            onChanged: (valor) =>
                setState(() => _piso = int.tryParse(valor ?? '')),
          ),
          const SizedBox(height: AppTheme.espacioLg),
          if (resultados.isEmpty)
            Tarjeta(
              child: Text(
                widget.consultorios.isEmpty
                    ? 'No hay consultorios disponibles.'
                    : 'No hay consultorios que coincidan con la búsqueda.',
              ),
            ),
          for (final consultorio in resultados)
            Tarjeta(
              child: ListTile(
                title: Text('Consultorio ${consultorio.numero}'),
                subtitle: Text('Piso ${consultorio.piso}'),
              ),
            ),
        ],
      ),
    );
  }
}
