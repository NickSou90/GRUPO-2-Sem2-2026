import 'package:flutter/material.dart';

import '../../../routing/ruta_app.dart';
import '../../../data/services/sesion_actual.dart';
import '../../compartidas/cuenta/seccion_cuenta.dart';
import '../../componentes/panel/barra_panel.dart';
import '../../estilos/app_theme.dart';

enum SeccionFuncionario {
  inicio(
    texto: 'Inicio',
    descripcion: 'Módulos y funciones disponibles para funcionarios.',
    icono: Icons.home_outlined,
    ruta: RutaApp.funcionario,
  ),
  altaTurno(
    texto: 'Alta de turno',
    descripcion: 'Registre un nuevo turno semanal de atención.',
    icono: Icons.add_circle_outline,
    ruta: RutaApp.funcionarioAltaTurno,
  ),
  suspenderTurno(
    texto: 'Suspender turno',
    descripcion: 'Suspenda temporal o permanentemente un turno semanal.',
    icono: Icons.event_busy_outlined,
    ruta: RutaApp.funcionarioSuspenderTurno,
  ),
  habilitarTurno(
    texto: 'Habilitar turno',
    descripcion: 'Rehabilite un turno suspendido y, si es necesario, cambie el día o el horario semanal.',
    icono: Icons.event_available_outlined,
    ruta: RutaApp.funcionarioHabilitarTurno,
  ),
  turnosConsultorio(
    texto: 'Turnos por consultorio',
    descripcion: 'Filtre los turnos existentes por consultorio y, opcionalmente, por día de la semana.',
    icono: Icons.meeting_room_outlined,
    ruta: RutaApp.funcionarioTurnosConsultorio,
  ),
  emitirOrden(
    texto: 'Emitir orden',
    descripcion: 'Emita una orden a partir de una reserva confirmada.',
    icono: Icons.receipt_long_outlined,
    ruta: RutaApp.funcionarioEmitirOrden,
  ),
  novedades(
    texto: 'Novedades',
    descripcion: 'Consulte los avisos y novedades de la institución.',
    icono: Icons.campaign_outlined,
    ruta: RutaApp.funcionarioNovedades,
  ),
  perfil(
    texto: 'Mi perfil',
    descripcion: 'Información personal disponible.',
    icono: Icons.person_outline,
    ruta: RutaApp.funcionarioPerfil,
  ),
  preferencias(
    texto: 'Preferencias',
    descripcion: 'Avisos, apariencia e idioma.',
    icono: Icons.tune,
    ruta: RutaApp.funcionarioPreferencias,
  ),
  seguridad(
    texto: 'Seguridad',
    descripcion: 'Contraseña y verificación en dos pasos.',
    icono: Icons.lock_outline,
    ruta: RutaApp.funcionarioSeguridad,
  );

  const SeccionFuncionario({
    required this.texto,
    required this.descripcion,
    required this.icono,
    required this.ruta,
  });

  final String texto;
  final String descripcion;
  final IconData icono;
  final RutaApp ruta;

  /// Pantalla del área de la cuenta (menú del usuario) que es esta sección,
  /// o null si es una sección de la navegación principal.
  SeccionCuenta? get cuenta => switch (this) {
    SeccionFuncionario.perfil => SeccionCuenta.perfil,
    SeccionFuncionario.preferencias => SeccionCuenta.preferencias,
    SeccionFuncionario.seguridad => SeccionCuenta.seguridad,
    _ => null,
  };

  /// Sección de la pantalla [cuenta] del área de la cuenta.
  static SeccionFuncionario deCuenta(SeccionCuenta cuenta) =>
      values.firstWhere((seccion) => seccion.cuenta == cuenta);
}

/// Barra superior del funcionario: misma barra que el panel del
/// administrador ([BarraPanel]) con el rótulo «Funcionario - MediSync».
class NavbarFuncionario extends StatelessWidget implements PreferredSizeWidget {
  const NavbarFuncionario({
    super.key,
    this.seccionActual = SeccionFuncionario.inicio,
    this.onSeleccionar,
    this.nombreUsuario = 'Funcionario',
    this.onAbrirCuenta,
    this.onCerrarSesion,
    this.sesion,
  });

  static const rotulo = 'Funcionario - MediSync';

  final SeccionFuncionario seccionActual;
  final ValueChanged<SeccionFuncionario>? onSeleccionar;
  final String nombreUsuario;
  final ValueChanged<SeccionCuenta>? onAbrirCuenta;
  final VoidCallback? onCerrarSesion;

  /// Secciones de la navegación (el perfil va en el menú de la cuenta).
  static final _secciones = [
    for (final seccion in SeccionFuncionario.values)
      if (seccion.cuenta == null) seccion,
  ];

  /// Sesión del usuario: con ella la barra muestra su foto de perfil
  /// (o sus iniciales); sin sesión (tests), el ícono de persona.
  final SesionActual? sesion;

  @override
  Size get preferredSize => const Size.fromHeight(AppTheme.altoBarraAdmin);

  Widget _opcion(BuildContext context, SeccionFuncionario seccion) {
    final seleccionar = onSeleccionar;
    final seleccionada = seccion == seccionActual;
    return TextButton(
      onPressed: seleccionar == null ? null : () => seleccionar(seccion),
      style: BarraPanel.estiloOpcion(
        seleccionada,
        paleta: AppTheme.paleta(context),
      ),
      child: Semantics(selected: seleccionada, child: Text(seccion.texto)),
    );
  }

  Widget _menuCompacto() => PopupMenuButton<int>(
    tooltip: 'Abrir navegación',
    icon: const Icon(Icons.menu),
    onSelected: (indice) => onSeleccionar?.call(_secciones[indice]),
    itemBuilder: (context) => [
      for (var i = 0; i < _secciones.length; i++)
        CheckedPopupMenuItem<int>(
          value: i,
          enabled: onSeleccionar != null,
          checked: _secciones[i] == seccionActual,
          child: Text(
            _secciones[i].texto,
            style: AppTheme.estiloConPaleta(
              context,
              AppTheme.textoNavegacionAdmin,
            ),
          ),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return BarraPanel(
      rotulo: rotulo,
      nombreUsuario: nombreUsuario,
      onAbrirCuenta: onAbrirCuenta,
      onCerrarSesion: onCerrarSesion,
      sesion: sesion,
      anchoOpcionesExtendidas: BarraPanel.anchoOpciones(context, [
        for (final seccion in _secciones) seccion.texto,
      ]),
      opcionesExtendidas: Row(
        mainAxisSize: MainAxisSize.min,
        children: [for (final seccion in _secciones) _opcion(context, seccion)],
      ),
      opcionesCompactas: _menuCompacto(),
    );
  }
}
