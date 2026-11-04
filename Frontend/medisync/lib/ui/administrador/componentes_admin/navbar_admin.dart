import 'package:flutter/material.dart';

import '../../componentes/barra_navegacion.dart';
import '../../estilos/app_theme.dart';
import '../navegacion/seccion_admin.dart';

export '../navegacion/seccion_admin.dart';

class NavbarAdmin extends StatelessWidget implements PreferredSizeWidget {
  const NavbarAdmin({
    super.key,
    this.seccionActual = SeccionAdmin.inicio,
    this.onSeleccionar,
    this.nombreUsuario = 'Administrador',
    this.onCerrarSesion,
    this.onVerPerfil,
  });

  final SeccionAdmin seccionActual;
  final ValueChanged<SeccionAdmin>? onSeleccionar;
  final String nombreUsuario;
  final VoidCallback? onCerrarSesion;
  final VoidCallback? onVerPerfil;

  static const _altas = [
    (seccion: SeccionAdmin.altaPacientes, texto: 'Pacientes'),
    (seccion: SeccionAdmin.altaUsuarios, texto: 'Usuarios'),
    (seccion: SeccionAdmin.altaEspecialidades, texto: 'Especialidades'),
    (seccion: SeccionAdmin.altaConsultorios, texto: 'Consultorios'),
  ];

  ButtonStyle _estilo(BuildContext context, bool seleccionada) {
    return TextButton.styleFrom(
      minimumSize: const Size(48, 44),
      foregroundColor: AppTheme.primario,
      backgroundColor: seleccionada
          ? AppTheme.primarioSuave
          : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radio),
      ),
      textStyle: AppTheme.textoNavegacion,
    );
  }

  Widget _opcion(
    BuildContext context,
    SeccionAdmin seccion,
    String texto, {
    bool conIcono = true,
  }) {
    final seleccionada = seccion == seccionActual;
    return Semantics(
      key: ValueKey('admin-nav-${seccion.name}'),
      selected: seleccionada,
      child: MenuItemButton(
        onPressed: onSeleccionar == null ? null : () => onSeleccionar!(seccion),
        style: _estilo(context, seleccionada),
        leadingIcon: conIcono ? Icon(seccion.icono, size: 20) : null,
        child: Text(texto),
      ),
    );
  }

  List<Widget> _opciones(BuildContext context, {bool extendida = false}) {
    final altaSeleccionada = _altas.any(
      (alta) => alta.seccion == seccionActual,
    );
    return [
      _opcion(context, SeccionAdmin.inicio, 'Inicio', conIcono: !extendida),
      Semantics(
        key: const ValueKey('admin-nav-altas'),
        selected: altaSeleccionada,
        child: SubmenuButton(
          style: _estilo(context, altaSeleccionada),
          leadingIcon: extendida
              ? null
              : const Icon(Icons.add_circle_outline, size: 20),
          menuChildren: [
            for (final alta in _altas)
              _opcion(context, alta.seccion, alta.texto),
          ],
          child: const Text('Altas'),
        ),
      ),
      _opcion(
        context,
        SeccionAdmin.listadoEspecialidades,
        'Especialidades',
        conIcono: !extendida,
      ),
      _opcion(
        context,
        SeccionAdmin.listadoUsuarios,
        'Usuarios',
        conIcono: !extendida,
      ),
      _opcion(
        context,
        SeccionAdmin.listadoConsultorios,
        'Consultorios',
        conIcono: !extendida,
      ),
      _opcion(
        context,
        SeccionAdmin.estadisticas,
        'Estadísticas',
        conIcono: !extendida,
      ),
      _opcion(
        context,
        SeccionAdmin.novedades,
        'Novedades',
        conIcono: !extendida,
      ),
    ];
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final extendida =
            constraints.maxWidth >= 1440 &&
            MediaQuery.textScalerOf(context).scale(14) <= 20;
        final tema = Theme.of(context);

        return BarraNavegacion(
          opcionesExtendidas: extendida
              ? MenuBar(
                  style: const MenuStyle(
                    elevation: WidgetStatePropertyAll(0),
                    backgroundColor: WidgetStatePropertyAll(
                      Colors.transparent,
                    ),
                    padding: WidgetStatePropertyAll(EdgeInsets.zero),
                  ),
                  children: _opciones(context, extendida: true),
                )
              : null,
          opcionesCompactas: extendida
              ? null
              : MenuAnchor(
                  menuChildren: _opciones(context),
                  builder: (context, controller, child) => IconButton(
                    tooltip: 'Abrir navegación',
                    onPressed: () => controller.isOpen
                        ? controller.close()
                        : controller.open(),
                    icon: const Icon(Icons.menu),
                  ),
                ),
          acciones: [
            Container(
              padding: const EdgeInsets.only(left: AppTheme.espacioSm),
              margin: const EdgeInsets.only(right: AppTheme.espacioSm),
              decoration: BoxDecoration(
                border: Border(left: BorderSide(color: tema.dividerColor)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: constraints.maxWidth < 600 ? 16 : 18,
                    backgroundColor: AppTheme.primarioSuave,
                    child: const Icon(
                      Icons.person_outline,
                      size: 20,
                      color: AppTheme.primario,
                    ),
                  ),
                  const SizedBox(width: AppTheme.espacioSm),
                  Tooltip(
                    message: 'Ver mi perfil',
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: constraints.maxWidth < 600 ? 82 : 180,
                      ),
                      child: TextButton(
                        onPressed: onVerPerfil,
                        style: TextButton.styleFrom(
                          foregroundColor: AppTheme.primario,
                          textStyle: AppTheme.textoNavegacion,
                        ),
                        child: Text(
                          nombreUsuario,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cerrar sesión',
                    onPressed: onCerrarSesion,
                    icon: const Icon(Icons.logout),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
