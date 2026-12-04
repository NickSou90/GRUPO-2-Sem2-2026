import 'package:flutter/material.dart';

import '../../../routing/ruta_app.dart';
import '../../../data/services/sesion_actual.dart';
import '../../compartidas/cuenta/seccion_cuenta.dart';
import '../../componentes/panel/barra_panel.dart';
import '../../estilos/app_theme.dart';
import '../../../l10n/idioma_app.dart';

enum SeccionFuncionario {
  inicio(icono: Icons.home_outlined, ruta: RutaApp.funcionario),
  altaTurno(icono: Icons.add_circle_outline, ruta: RutaApp.funcionarioAltaTurno),
  suspenderTurno(icono: Icons.event_busy_outlined, ruta: RutaApp.funcionarioSuspenderTurno),
  habilitarTurno(icono: Icons.event_available_outlined, ruta: RutaApp.funcionarioHabilitarTurno),
  turnosConsultorio(icono: Icons.meeting_room_outlined, ruta: RutaApp.funcionarioTurnosConsultorio),
  emitirOrden(icono: Icons.receipt_long_outlined, ruta: RutaApp.funcionarioEmitirOrden),
  novedades(icono: Icons.campaign_outlined, ruta: RutaApp.funcionarioNovedades),
  perfil(icono: Icons.person_outline, ruta: RutaApp.funcionarioPerfil),
  preferencias(icono: Icons.tune, ruta: RutaApp.funcionarioPreferencias),
  seguridad(icono: Icons.lock_outline, ruta: RutaApp.funcionarioSeguridad);

  const SeccionFuncionario({required this.icono, required this.ruta});

  String get texto => switch (this) {
    SeccionFuncionario.inicio => textosActuales.publicaInicio,
    SeccionFuncionario.altaTurno => textosActuales.funAltaTurno,
    SeccionFuncionario.suspenderTurno => textosActuales.funSuspenderTurno,
    SeccionFuncionario.habilitarTurno => textosActuales.funHabilitarTurno,
    SeccionFuncionario.turnosConsultorio => textosActuales.funTurnosPorConsultorio,
    SeccionFuncionario.emitirOrden => textosActuales.funEmitirOrden,
    SeccionFuncionario.novedades => textosActuales.novedadesTitulo,
    SeccionFuncionario.perfil => textosActuales.perfilTitulo,
    SeccionFuncionario.preferencias => textosActuales.preferenciasTitulo,
    SeccionFuncionario.seguridad => textosActuales.cuentaSeguridad,
  };

  String get descripcion => switch (this) {
    SeccionFuncionario.inicio => textosActuales.funInicioDescripcion,
    SeccionFuncionario.altaTurno => textosActuales.funAltaTurnoDescripcion,
    SeccionFuncionario.suspenderTurno => textosActuales.funSuspenderTurnoDescripcion,
    SeccionFuncionario.habilitarTurno => textosActuales.funHabilitarTurnoDescripcion,
    SeccionFuncionario.turnosConsultorio => textosActuales.funTurnosPorConsultorioDescripcion,
    SeccionFuncionario.emitirOrden => textosActuales.funEmitirOrdenDescripcion,
    SeccionFuncionario.novedades => textosActuales.medNovedadesDescripcion,
    SeccionFuncionario.perfil => textosActuales.funPerfilDescripcion,
    SeccionFuncionario.preferencias => textosActuales.pacPreferenciasDescripcion,
    SeccionFuncionario.seguridad => textosActuales.pacSeguridadDescripcion,
  };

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
    String? nombreUsuario,
    this.onAbrirCuenta,
    this.onCerrarSesion,
    this.sesion,
  }) : _nombreUsuarioPropio = nombreUsuario;

  static String get rotulo => textosActuales.funTituloPestana;

  final SeccionFuncionario seccionActual;
  final ValueChanged<SeccionFuncionario>? onSeleccionar;
  final String? _nombreUsuarioPropio;
  String get nombreUsuario => _nombreUsuarioPropio ?? textosActuales.rolFuncionario;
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
    tooltip: textosActuales.pacAbrirNavegacion,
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
