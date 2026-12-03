import 'package:flutter/material.dart';

import '../../../routing/ruta_app.dart';
import '../../../data/services/sesion_actual.dart';
import '../../compartidas/cuenta/seccion_cuenta.dart';
import '../../componentes/panel/barra_panel.dart';
import '../../estilos/app_theme.dart';
import '../../../l10n/idioma_app.dart';

enum SeccionPaciente {
  inicio(RutaApp.paciente, icono: Icons.home_outlined),
  reservarOrden(RutaApp.pacienteReservarOrden, icono: Icons.edit_calendar_outlined),
  historiaClinica(RutaApp.pacienteHistoriaClinica, icono: Icons.assignment_outlined),
  // D1 (plan RF-10 web): SOLO la etiqueta cambia («Reservas»): el id del
  // enum, la ruta `/paciente/reservas-vigentes` y los deep links quedan
  // congelados (deuda de rename §9.2 del plan).
  reservasVigentes(RutaApp.pacienteReservasVigentes, icono: Icons.event_note_outlined),
  pases(RutaApp.pacientePases, icono: Icons.verified_outlined),
  novedades(RutaApp.pacienteNovedades, icono: Icons.campaign_outlined),
  perfil(RutaApp.pacientePerfil, icono: Icons.person_outline),
  preferencias(RutaApp.pacientePreferencias, icono: Icons.tune),
  seguridad(RutaApp.pacienteSeguridad, icono: Icons.lock_outline);

  const SeccionPaciente(this.ruta, {required this.icono});

  final RutaApp ruta;
  final IconData icono;

  String get texto => switch (this) {
    SeccionPaciente.inicio => textosActuales.publicaInicio,
    SeccionPaciente.reservarOrden => textosActuales.pacReservarOrden,
    SeccionPaciente.historiaClinica => textosActuales.pacHistoriaClinica,
    SeccionPaciente.reservasVigentes => textosActuales.pacReservas,
    SeccionPaciente.pases => textosActuales.pacMisPases,
    SeccionPaciente.novedades => textosActuales.novedadesTitulo,
    SeccionPaciente.perfil => textosActuales.perfilTitulo,
    SeccionPaciente.preferencias => textosActuales.preferenciasTitulo,
    SeccionPaciente.seguridad => textosActuales.cuentaSeguridad,
  };

  String get descripcion => switch (this) {
    SeccionPaciente.inicio => textosActuales.pacInicioDescripcion,
    SeccionPaciente.reservarOrden => textosActuales.pacReservarOrdenDescripcion,
    SeccionPaciente.historiaClinica => textosActuales.pacHistoriaClinicaDescripcion,
    SeccionPaciente.reservasVigentes => textosActuales.pacReservasDescripcion,
    SeccionPaciente.pases => textosActuales.pacMisPasesDescripcion,
    SeccionPaciente.novedades => textosActuales.pacNovedadesDescripcion,
    SeccionPaciente.perfil => textosActuales.pacPerfilDescripcion,
    SeccionPaciente.preferencias => textosActuales.pacPreferenciasDescripcion,
    SeccionPaciente.seguridad => textosActuales.pacSeguridadDescripcion,
  };

  /// Pantalla del área de la cuenta (menú del usuario) que es esta sección,
  /// o null si es una sección de la navegación principal.
  SeccionCuenta? get cuenta => switch (this) {
    SeccionPaciente.perfil => SeccionCuenta.perfil,
    SeccionPaciente.preferencias => SeccionCuenta.preferencias,
    SeccionPaciente.seguridad => SeccionCuenta.seguridad,
    _ => null,
  };

  /// Sección de la pantalla [cuenta] del área de la cuenta.
  static SeccionPaciente deCuenta(SeccionCuenta cuenta) =>
      values.firstWhere((seccion) => seccion.cuenta == cuenta);
}

/// Barra superior del paciente en escritorio: misma barra que los paneles
/// del administrador y del funcionario ([BarraPanel]) con el rótulo
/// «Paciente - MediSync». El cliente móvil usa su propia tab bar.
class NavbarPaciente extends StatelessWidget implements PreferredSizeWidget {
  const NavbarPaciente({
    super.key,
    this.seccionActual = SeccionPaciente.inicio,
    this.onSeleccionar,
    String? nombreUsuario,
    this.onAbrirCuenta,
    this.onCerrarSesion,
    this.sesion,
  }) : _nombrePropio = nombreUsuario;

  static String get rotulo => textosActuales.pacTituloPestana;

  /// Nombre de la cuenta cuando no hay sesión iniciada (tests y demos).
  static String get nombrePorDefecto => textosActuales.rolPaciente;

  final SeccionPaciente seccionActual;
  final ValueChanged<SeccionPaciente>? onSeleccionar;
  final String? _nombrePropio;
  String get nombreUsuario => _nombrePropio ?? nombrePorDefecto;
  final ValueChanged<SeccionCuenta>? onAbrirCuenta;
  final VoidCallback? onCerrarSesion;

  /// Secciones de la navegación (el perfil va en el menú de la cuenta).
  static final _secciones = [
    for (final seccion in SeccionPaciente.values)
      if (seccion.cuenta == null) seccion,
  ];

  /// Sesión del usuario: con ella la barra muestra su foto de perfil
  /// (o sus iniciales); sin sesión (tests), el ícono de persona.
  final SesionActual? sesion;

  @override
  Size get preferredSize => const Size.fromHeight(AppTheme.altoBarraAdmin);

  Widget _opcion(BuildContext context, SeccionPaciente seccion) {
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

  Widget _menuCompacto(BuildContext context) => PopupMenuButton<int>(
    tooltip: textosActuales.pacAbrirNavegacion,
    icon: Icon(Icons.menu, color: AppTheme.paleta(context).texto),
    onSelected: (indice) => onSeleccionar?.call(_secciones[indice]),
    itemBuilder: (context) => [
      for (var i = 0; i < _secciones.length; i++)
        CheckedPopupMenuItem<int>(
          value: i,
          enabled: onSeleccionar != null,
          checked: _secciones[i] == seccionActual,
          child: Text(
            _secciones[i].texto,
            style: AppTheme.textoNavegacionAdmin.copyWith(
              color: AppTheme.paleta(context).texto,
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
        children: [
          for (final seccion in _secciones) _opcion(context, seccion),
        ],
      ),
      opcionesCompactas: _menuCompacto(context),
    );
  }
}
