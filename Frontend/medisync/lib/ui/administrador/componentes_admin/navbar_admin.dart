import 'package:flutter/material.dart';

import '../../../data/services/sesion_actual.dart';
import '../../componentes/avatar_usuario.dart';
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
    this.sesion,
  });

  final SeccionAdmin seccionActual;
  final ValueChanged<SeccionAdmin>? onSeleccionar;
  final String nombreUsuario;
  final VoidCallback? onCerrarSesion;
  final VoidCallback? onVerPerfil;

  /// Sesión del usuario: con ella el avatar muestra su foto de perfil
  /// (o sus iniciales); sin sesión, el ícono genérico de persona.
  final SesionActual? sesion;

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
      backgroundColor: seleccionada ? AppTheme.primarioSuave : null,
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

  /// Textos de la barra extendida, en el mismo orden que [_opciones].
  static const _textosExtendidos = [
    'Inicio',
    'Altas',
    'Especialidades',
    'Usuarios',
    'Consultorios',
    'Estadísticas',
    'Novedades',
  ];

  double _anchoExtendido(BuildContext context) {
    var ancho = BarraNavegacion.holgura;
    for (final texto in _textosExtendidos) {
      // MenuItemButton usa un ancho mínimo de 48 (ver [_estilo]).
      ancho += BarraNavegacion.anchoBoton(context, texto, minimo: 48);
    }
    return ancho;
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final tema = Theme.of(context);
        final angosta = constraints.maxWidth < AppTheme.anchoMovil;
        final radioAvatar = angosta ? 16.0 : 18.0;
        final anchoMaximoNombre = angosta ? 82.0 : 180.0;
        final anchoNombre = BarraNavegacion.anchoBoton(context, nombreUsuario);

        return BarraNavegacion(
          anchoOpcionesExtendidas: _anchoExtendido(context),
          // Separador + avatar + nombre + cerrar sesión (ver `acciones`).
          anchoAcciones:
              AppTheme.espacioSm * 3 +
              radioAvatar * 2 +
              (anchoNombre < anchoMaximoNombre
                  ? anchoNombre
                  : anchoMaximoNombre) +
              kMinInteractiveDimension,
          opcionesExtendidas: MenuBar(
            style: const MenuStyle(
              elevation: WidgetStatePropertyAll(0),
              backgroundColor: WidgetStatePropertyAll(Colors.transparent),
              padding: WidgetStatePropertyAll(EdgeInsets.zero),
            ),
            children: _opciones(context, extendida: true),
          ),
          opcionesCompactas: MenuAnchor(
            menuChildren: _opciones(context),
            builder: (context, controller, child) => IconButton(
              tooltip: 'Abrir navegación',
              onPressed: () =>
                  controller.isOpen ? controller.close() : controller.open(),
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
                  InkWell(
                    key: const Key('avatar-ver-perfil'),
                    customBorder: const CircleBorder(),
                    onTap: onVerPerfil,
                    child: AvatarUsuario(sesion: sesion, radio: radioAvatar),
                  ),
                  const SizedBox(width: AppTheme.espacioSm),
                  Tooltip(
                    message: 'Ver mi perfil',
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: anchoMaximoNombre),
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
