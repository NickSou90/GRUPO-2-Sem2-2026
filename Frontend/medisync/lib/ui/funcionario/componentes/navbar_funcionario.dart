import 'package:flutter/material.dart';

import '../../../routing/ruta_app.dart';
import '../../componentes/barra_navegacion.dart';
import '../../estilos/app_theme.dart';
import '../../../data/services/sesion_actual.dart';
import '../../componentes/acciones_usuario.dart';
import '../../componentes/avatar_usuario.dart';

enum SeccionFuncionario {
  inicio(
    texto: 'Inicio',
    descripcion: 'Módulos y funciones disponibles para funcionarios.',
    icono: Icons.home_outlined,
    ruta: RutaApp.funcionario,
  ),
  altaTurno(
    texto: 'Alta de turno',
    descripcion: 'Registrá un nuevo turno semanal de atención.',
    icono: Icons.add_circle_outline,
    ruta: RutaApp.funcionarioAltaTurno,
  ),
  suspenderTurno(
    texto: 'Suspender turno',
    descripcion: 'Suspendé temporal o permanentemente un turno semanal.',
    icono: Icons.event_busy_outlined,
    ruta: RutaApp.funcionarioSuspenderTurno,
  ),
  habilitarTurno(
    texto: 'Habilitar turno',
    descripcion: 'Rehabilitá un turno suspendido y, si es necesario, cambiá el día o el horario semanal.',
    icono: Icons.event_available_outlined,
    ruta: RutaApp.funcionarioHabilitarTurno,
  ),
  turnosConsultorio(
    texto: 'Turnos por consultorio',
    descripcion: 'Filtrá los turnos existentes por consultorio y, opcionalmente, por día de la semana.',
    icono: Icons.meeting_room_outlined,
    ruta: RutaApp.funcionarioTurnosConsultorio,
  ),
  emitirOrden(
    texto: 'Emitir orden',
    descripcion: 'Emití una orden a partir de una reserva confirmada.',
    icono: Icons.receipt_long_outlined,
    ruta: RutaApp.funcionarioEmitirOrden,
  ),
  novedades(
    texto: 'Novedades',
    descripcion: 'Consultá los avisos y novedades de la institución.',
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

class NavbarFuncionario extends StatelessWidget implements PreferredSizeWidget {
  const NavbarFuncionario({
    super.key,
    this.seccionActual = SeccionFuncionario.inicio,
    this.onSeleccionar,
    this.onVerPerfil,
    this.onCerrarSesion,
    this.sesion,
  });

  final SeccionFuncionario seccionActual;
  final ValueChanged<SeccionFuncionario>? onSeleccionar;
  final VoidCallback? onVerPerfil;
  final VoidCallback? onCerrarSesion;

  /// Sesión del usuario: con ella la barra muestra su foto de perfil
  /// (o sus iniciales). Sin sesión (tests) no se muestra avatar.
  final SesionActual? sesion;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final seleccionar = onSeleccionar;

    // el ancho de la barra decide si el nombre entra junto a la foto
    return LayoutBuilder(
      builder: (context, constraints) => BarraNavegacion(
        acciones: [
          if (onVerPerfil != null)
            AccionesUsuario(
              nombre: nombreParaBarra(sesion, 'Funcionario'),
              onVerPerfil: onVerPerfil,
              onCerrarSesion: onCerrarSesion,
              avatar: sesion == null ? null : AvatarUsuario(sesion: sesion),
              compacta: constraints.maxWidth < AppTheme.anchoMovil,
            ),
        ],
        opciones: [
          for (final seccion in SeccionFuncionario.values.where(
            (item) => item != SeccionFuncionario.perfil,
          ))
            OpcionNavegacion(
              texto: seccion.texto,
              seleccionada: seccion == seccionActual,
              onSeleccionar: seleccionar == null
                  ? null
                  : () => seleccionar(seccion),
            ),
        ],
      ),
    );
  }
}
