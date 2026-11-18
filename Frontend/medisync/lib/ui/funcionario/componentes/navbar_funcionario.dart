import 'package:flutter/material.dart';

import '../../../routing/ruta_app.dart';
import '../../../data/services/sesion_actual.dart';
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
}

/// Barra superior del funcionario: misma barra que el panel del
/// administrador ([BarraPanel]) con el rótulo «Funcionario - MediSync».
class NavbarFuncionario extends StatelessWidget implements PreferredSizeWidget {
  const NavbarFuncionario({
    super.key,
    this.seccionActual = SeccionFuncionario.inicio,
    this.onSeleccionar,
    this.nombreUsuario = 'Funcionario',
    this.onVerPerfil,
    this.onCerrarSesion,
    this.sesion,
  });

  static const rotulo = 'Funcionario - MediSync';

  final SeccionFuncionario seccionActual;
  final ValueChanged<SeccionFuncionario>? onSeleccionar;
  final String nombreUsuario;
  final VoidCallback? onVerPerfil;
  final VoidCallback? onCerrarSesion;

  /// Secciones de la navegación (el perfil va en el menú de la cuenta).
  static final _secciones = [
    for (final seccion in SeccionFuncionario.values)
      if (seccion != SeccionFuncionario.perfil) seccion,
  ];

  /// Sesión del usuario: con ella la barra muestra su foto de perfil
  /// (o sus iniciales); sin sesión (tests), el ícono de persona.
  final SesionActual? sesion;

  @override
  Size get preferredSize => const Size.fromHeight(AppTheme.altoBarraAdmin);

  Widget _opcion(SeccionFuncionario seccion) {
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
