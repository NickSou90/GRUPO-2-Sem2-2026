import 'package:flutter/material.dart';

import '../../../routing/ruta_app.dart';
import '../../../data/services/sesion_actual.dart';
import '../../componentes/panel/barra_panel.dart';
import '../../estilos/app_theme.dart';

enum SeccionPaciente {
  inicio(
    'Inicio',
    RutaApp.paciente,
    descripcion: 'Su espacio de atención y novedades institucionales.',
    icono: Icons.home_outlined,
  ),
  reservarOrden(
    'Reservar orden',
    RutaApp.pacienteReservarOrden,
    descripcion: 'Elija especialidad, médico y horario para su consulta.',
    icono: Icons.edit_calendar_outlined,
  ),
  historiaClinica(
    'Historia clínica',
    RutaApp.pacienteHistoriaClinica,
    descripcion: 'Consulte la información de sus consultas realizadas.',
    icono: Icons.assignment_outlined,
  ),
  // D1 (plan RF-10 web): SOLO la etiqueta cambia («Reservas»): el id del
  // enum, la ruta `/paciente/reservas-vigentes` y los deep links quedan
  // congelados (deuda de rename §9.2 del plan).
  reservasVigentes(
    'Reservas',
    RutaApp.pacienteReservasVigentes,
    descripcion: 'Revise sus reservas próximas y pasadas, o cancele una.',
    icono: Icons.event_note_outlined,
  ),
  pases(
    'Mis pases',
    RutaApp.pacientePases,
    descripcion: 'Vea sus pases a especialidades y cuándo vencen.',
    icono: Icons.verified_outlined,
  ),
  novedades(
    'Novedades',
    RutaApp.pacienteNovedades,
    descripcion: 'Avisos y novedades de la institución.',
    icono: Icons.campaign_outlined,
  ),
  perfil(
    'Mi perfil',
    RutaApp.pacientePerfil,
    descripcion: 'Consulte y actualice sus datos personales.',
    icono: Icons.person_outline,
  );

  const SeccionPaciente(
    this.texto,
    this.ruta, {
    required this.descripcion,
    required this.icono,
  });

  final String texto;
  final RutaApp ruta;
  final String descripcion;
  final IconData icono;
}

/// Barra superior del paciente en escritorio: misma barra que los paneles
/// del administrador y del funcionario ([BarraPanel]) con el rótulo
/// «Paciente - MediSync». El cliente móvil usa su propia tab bar.
class NavbarPaciente extends StatelessWidget implements PreferredSizeWidget {
  const NavbarPaciente({
    super.key,
    this.seccionActual = SeccionPaciente.inicio,
    this.onSeleccionar,
    this.nombreUsuario = nombrePorDefecto,
    this.onVerPerfil,
    this.onCerrarSesion,
    this.sesion,
  });

  static const rotulo = 'Paciente - MediSync';

  /// Nombre de la cuenta cuando no hay sesión iniciada (tests y demos).
  static const nombrePorDefecto = 'Paciente';

  final SeccionPaciente seccionActual;
  final ValueChanged<SeccionPaciente>? onSeleccionar;
  final String nombreUsuario;
  final VoidCallback? onVerPerfil;
  final VoidCallback? onCerrarSesion;

  /// Secciones de la navegación (el perfil va en el menú de la cuenta).
  static final _secciones = [
    for (final seccion in SeccionPaciente.values)
      if (seccion != SeccionPaciente.perfil) seccion,
  ];

  /// Sesión del usuario: con ella la barra muestra su foto de perfil
  /// (o sus iniciales); sin sesión (tests), el ícono de persona.
  final SesionActual? sesion;

  @override
  Size get preferredSize => const Size.fromHeight(AppTheme.altoBarraAdmin);

  Widget _opcion(SeccionPaciente seccion) {
    final seleccionar = onSeleccionar;
    final seleccionada = seccion == seccionActual;
    return TextButton(
      onPressed: seleccionar == null ? null : () => seleccionar(seccion),
      style: BarraPanel.estiloOpcion(seleccionada),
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
            style: AppTheme.textoNavegacionAdmin,
          ),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return BarraPanel(
      rotulo: rotulo,
      nombreUsuario: nombreUsuario,
      onVerPerfil: onVerPerfil,
      onCerrarSesion: onCerrarSesion,
      sesion: sesion,
      anchoOpcionesExtendidas: BarraPanel.anchoOpciones(context, [
        for (final seccion in _secciones) seccion.texto,
      ]),
      opcionesExtendidas: Row(
        mainAxisSize: MainAxisSize.min,
        children: [for (final seccion in _secciones) _opcion(seccion)],
      ),
      opcionesCompactas: _menuCompacto(),
    );
  }
}
