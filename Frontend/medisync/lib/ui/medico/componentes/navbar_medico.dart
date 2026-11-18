import 'package:flutter/material.dart';

import '../../../routing/ruta_app.dart';
import '../../../data/services/sesion_actual.dart';
import '../../componentes/panel/barra_panel.dart';
import '../../estilos/app_theme.dart';

enum SeccionMedico {
  inicio(
    'Inicio',
    RutaApp.medico,
    descripcion: 'Módulos y funciones disponibles para médicos.',
    icono: Icons.home_outlined,
  ),
  turnos(
    'Mis turnos',
    RutaApp.medicoTurnos,
    descripcion: 'Consulte su agenda semanal y quién reservó en cada turno.',
    icono: Icons.calendar_month_outlined,
  ),
  crearConsulta(
    'Crear Consulta',
    RutaApp.medicoCrearConsulta,
    descripcion:
        'Elija un paciente con la orden emitida y registre su consulta.',
    icono: Icons.note_add_outlined,
  ),
  otorgarPase(
    'Otorgar pase',
    RutaApp.medicoOtorgarPase,
    descripcion: 'Otorgue un pase a otra especialidad o renueve uno existente.',
    icono: Icons.north_east,
  ),
  novedades(
    'Novedades',
    RutaApp.medicoNovedades,
    descripcion: 'Consulte los avisos y novedades de la institución.',
    icono: Icons.campaign_outlined,
  ),
  perfil(
    'Mi perfil',
    RutaApp.medicoPerfil,
    descripcion: 'Consulte y actualice su información personal.',
    icono: Icons.person_outline,
  );

  const SeccionMedico(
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

/// Barra superior del médico: misma barra que los paneles del
/// administrador y del funcionario ([BarraPanel]) con el rótulo
/// «Médico - MediSync».
class NavbarMedico extends StatelessWidget implements PreferredSizeWidget {
  const NavbarMedico({
    super.key,
    this.seccionActual = SeccionMedico.inicio,
    this.onSeleccionar,
    this.nombreUsuario = nombrePorDefecto,
    this.onVerPerfil,
    this.onCerrarSesion,
    this.sesion,
  });

  static const rotulo = 'Médico - MediSync';

  /// Nombre de la cuenta cuando no hay sesión iniciada (tests y demos).
  static const nombrePorDefecto = 'Médico';

  final SeccionMedico seccionActual;
  final ValueChanged<SeccionMedico>? onSeleccionar;
  final String nombreUsuario;
  final VoidCallback? onVerPerfil;
  final VoidCallback? onCerrarSesion;

  /// Secciones de la navegación (el perfil va en el menú de la cuenta).
  static final _secciones = [
    for (final seccion in SeccionMedico.values)
      if (seccion != SeccionMedico.perfil) seccion,
  ];

  /// Sesión del usuario: con ella la barra muestra su foto de perfil
  /// (o sus iniciales); sin sesión (tests), el ícono de persona.
  final SesionActual? sesion;

  @override
  Size get preferredSize => const Size.fromHeight(AppTheme.altoBarraAdmin);

  Widget _opcion(SeccionMedico seccion) {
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
