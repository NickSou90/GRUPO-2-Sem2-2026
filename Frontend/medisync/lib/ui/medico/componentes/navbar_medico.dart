import 'package:flutter/material.dart';

import '../../../routing/ruta_app.dart';
import '../../../data/services/sesion_actual.dart';
import '../../compartidas/cuenta/seccion_cuenta.dart';
import '../../componentes/panel/barra_panel.dart';
import '../../estilos/app_theme.dart';
import '../../../l10n/idioma_app.dart';

enum SeccionMedico {
  inicio(RutaApp.medico, icono: Icons.home_outlined),
  turnos(RutaApp.medicoTurnos, icono: Icons.calendar_month_outlined),
  crearConsulta(RutaApp.medicoCrearConsulta, icono: Icons.note_add_outlined),
  otorgarPase(RutaApp.medicoOtorgarPase, icono: Icons.north_east),
  novedades(RutaApp.medicoNovedades, icono: Icons.campaign_outlined),
  perfil(RutaApp.medicoPerfil, icono: Icons.person_outline),
  preferencias(RutaApp.medicoPreferencias, icono: Icons.tune),
  seguridad(RutaApp.medicoSeguridad, icono: Icons.lock_outline);

  const SeccionMedico(this.ruta, {required this.icono});

  String get texto => switch (this) {
    SeccionMedico.inicio => textosActuales.publicaInicio,
    SeccionMedico.turnos => textosActuales.medMisTurnos,
    SeccionMedico.crearConsulta => textosActuales.medCrearConsulta,
    SeccionMedico.otorgarPase => textosActuales.medOtorgarPase,
    SeccionMedico.novedades => textosActuales.novedadesTitulo,
    SeccionMedico.perfil => textosActuales.perfilTitulo,
    SeccionMedico.preferencias => textosActuales.preferenciasTitulo,
    SeccionMedico.seguridad => textosActuales.cuentaSeguridad,
  };

  String get descripcion => switch (this) {
    SeccionMedico.inicio => textosActuales.medInicioDescripcion,
    SeccionMedico.turnos => textosActuales.medMisTurnosDescripcion,
    SeccionMedico.crearConsulta => textosActuales.medCrearConsultaDescripcion,
    SeccionMedico.otorgarPase => textosActuales.medOtorgarPaseDescripcion,
    SeccionMedico.novedades => textosActuales.medNovedadesDescripcion,
    SeccionMedico.perfil => textosActuales.medPerfilDescripcion,
    SeccionMedico.preferencias => textosActuales.pacPreferenciasDescripcion,
    SeccionMedico.seguridad => textosActuales.pacSeguridadDescripcion,
  };

  final RutaApp ruta;
  final IconData icono;

  /// Pantalla del área de la cuenta (menú del usuario) que es esta sección,
  /// o null si es una sección de la navegación principal.
  SeccionCuenta? get cuenta => switch (this) {
    SeccionMedico.perfil => SeccionCuenta.perfil,
    SeccionMedico.preferencias => SeccionCuenta.preferencias,
    SeccionMedico.seguridad => SeccionCuenta.seguridad,
    _ => null,
  };

  /// Sección de la pantalla [cuenta] del área de la cuenta.
  static SeccionMedico deCuenta(SeccionCuenta cuenta) =>
      values.firstWhere((seccion) => seccion.cuenta == cuenta);
}

/// Barra superior del médico: misma barra que los paneles del
/// administrador y del funcionario ([BarraPanel]) con el rótulo
/// «Médico - MediSync».
class NavbarMedico extends StatelessWidget implements PreferredSizeWidget {
  const NavbarMedico({
    super.key,
    this.seccionActual = SeccionMedico.inicio,
    this.onSeleccionar,
    String? nombreUsuario,
    this.onAbrirCuenta,
    this.onCerrarSesion,
    this.sesion,
  }) : _nombreUsuarioPropio = nombreUsuario;

  static String get rotulo => textosActuales.medTituloPestana;

  /// Nombre de la cuenta cuando no hay sesión iniciada (tests y demos).
  static String get nombrePorDefecto => textosActuales.rolMedico;

  final SeccionMedico seccionActual;
  final ValueChanged<SeccionMedico>? onSeleccionar;
  final String? _nombreUsuarioPropio;
  String get nombreUsuario => _nombreUsuarioPropio ?? nombrePorDefecto;
  final ValueChanged<SeccionCuenta>? onAbrirCuenta;
  final VoidCallback? onCerrarSesion;

  /// Secciones de la navegación (el perfil va en el menú de la cuenta).
  static final _secciones = [
    for (final seccion in SeccionMedico.values)
      if (seccion.cuenta == null) seccion,
  ];

  /// Sesión del usuario: con ella la barra muestra su foto de perfil
  /// (o sus iniciales); sin sesión (tests), el ícono de persona.
  final SesionActual? sesion;

  @override
  Size get preferredSize => const Size.fromHeight(AppTheme.altoBarraAdmin);

  Widget _opcion(BuildContext context, SeccionMedico seccion) {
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
