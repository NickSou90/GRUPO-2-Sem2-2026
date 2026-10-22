import 'package:flutter/material.dart';

import '../../../domain/models/catalogos.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import '../componentes_admin/seccion_admin_view.dart';
import '../navegacion/seccion_admin.dart';

class ListadoUsuariosView extends StatefulWidget {
  const ListadoUsuariosView({super.key, this.usuarios = const []});
  final List<Usuario> usuarios;

  @override
  State<ListadoUsuariosView> createState() => _ListadoUsuariosViewState();
}

class _ListadoUsuariosViewState extends State<ListadoUsuariosView> {
  String _busqueda = '';
  Perfil? _perfil;

  @override
  Widget build(BuildContext context) {
    final resultados = widget.usuarios
        .where(
          (usuario) =>
              '${usuario.nombre} ${usuario.apellido}'.toLowerCase().contains(
                _busqueda.trim().toLowerCase(),
              ) &&
              (_perfil == null || usuario.perfil == _perfil),
        )
        .toList();
    return SeccionAdminView(
      seccion: SeccionAdmin.listadoUsuarios,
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
            initialValue: 'todos',
            decoration: const InputDecoration(labelText: 'Tipo de usuario'),
            items: [
              const DropdownMenuItem(value: 'todos', child: Text('Todos')),
              for (final perfil in Perfil.values)
                DropdownMenuItem(value: perfil.name, child: Text(perfil.texto)),
            ],
            onChanged: (valor) => setState(
              () => _perfil = valor == 'todos'
                  ? null
                  : Perfil.values.byName(valor!),
            ),
          ),
          const SizedBox(height: AppTheme.espacioLg),
          if (resultados.isEmpty)
            Tarjeta(
              child: Text(
                widget.usuarios.isEmpty
                    ? 'No hay usuarios disponibles.'
                    : 'No hay usuarios que coincidan con la búsqueda.',
              ),
            ),
          for (final usuario in resultados)
            Tarjeta(
              child: ListTile(
                title: Text('${usuario.nombre} ${usuario.apellido}'),
                subtitle: Text(usuario.perfil.texto),
              ),
            ),
        ],
      ),
    );
  }
}
