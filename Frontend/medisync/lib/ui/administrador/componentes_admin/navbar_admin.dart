import 'package:flutter/material.dart';

import '../../../data/services/sesion_actual.dart';
import '../../compartidas/cuenta/seccion_cuenta.dart';
import '../../componentes/panel/barra_panel.dart';
import '../../estilos/app_theme.dart';
import '../navegacion/seccion_admin.dart';

export '../navegacion/seccion_admin.dart';

/// Barra superior del administrador.
///
/// Arriba, centrado, el rótulo «Administrador - MediSync». Debajo, el logo
/// a la izquierda, la navegación centrada y la cuenta («nombre ▾», con
/// «Mi perfil» y «Cerrar sesión») a la derecha. Unas ondas celestes tenues
/// decoran el fondo. Si la navegación no entra, pasa al menú hamburguesa.
class NavbarAdmin extends StatelessWidget implements PreferredSizeWidget {
  const NavbarAdmin({
    super.key,
    this.seccionActual = SeccionAdmin.inicio,
    this.onSeleccionar,
    this.nombreUsuario = 'Administrador',
    this.onCerrarSesion,
    this.onAbrirCuenta,
    this.sesion,
  });

  static const rotulo = 'Administrador - MediSync';
  static String get textoMiPerfil => BarraPanel.textoMiPerfil;
  static String get textoCerrarSesion => BarraPanel.textoCerrarSesion;
  static const claveCuenta = BarraPanel.claveCuenta;

  final SeccionAdmin seccionActual;
  final ValueChanged<SeccionAdmin>? onSeleccionar;
  final String nombreUsuario;
  final VoidCallback? onCerrarSesion;
  final ValueChanged<SeccionCuenta>? onAbrirCuenta;

  /// Sesión del usuario: con ella el avatar muestra su foto de perfil
  /// (o sus iniciales); sin sesión, el ícono genérico de persona.
  final SesionActual? sesion;

  static const _altas = [
    (seccion: SeccionAdmin.altaPacientes, texto: 'Pacientes'),
    (seccion: SeccionAdmin.altaUsuarios, texto: 'Usuarios'),
    (seccion: SeccionAdmin.altaEspecialidades, texto: 'Especialidades'),
    (seccion: SeccionAdmin.altaConsultorios, texto: 'Consultorios'),
  ];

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

  @override
  Size get preferredSize => const Size.fromHeight(AppTheme.altoBarraAdmin);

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
        style: BarraPanel.estiloOpcion(
          seleccionada,
          paleta: AppTheme.paleta(context),
        ),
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
          style: BarraPanel.estiloOpcion(
            altaSeleccionada,
            paleta: AppTheme.paleta(context),
          ),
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
        SeccionAdmin.auditoria,
        'Auditoría',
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
  Widget build(BuildContext context) {
    return BarraPanel(
      rotulo: rotulo,
      nombreUsuario: nombreUsuario,
      onAbrirCuenta: onAbrirCuenta,
      onCerrarSesion: onCerrarSesion,
      sesion: sesion,
      anchoOpcionesExtendidas: BarraPanel.anchoOpciones(
        context,
        _textosExtendidos,
      ),
      opcionesExtendidas: MenuBar(
        style: const MenuStyle(
          elevation: WidgetStatePropertyAll(0),
          backgroundColor: WidgetStatePropertyAll(AppTheme.transparente),
          padding: WidgetStatePropertyAll(EdgeInsets.zero),
        ),
        children: _opciones(context, extendida: true),
      ),
      opcionesCompactas: MenuAnchor(
        menuChildren: _opciones(context),
        builder: (context, controlador, child) => IconButton(
          tooltip: 'Abrir navegación',
          onPressed: () =>
              controlador.isOpen ? controlador.close() : controlador.open(),
          icon: const Icon(Icons.menu),
        ),
      ),
    );
  }
}
