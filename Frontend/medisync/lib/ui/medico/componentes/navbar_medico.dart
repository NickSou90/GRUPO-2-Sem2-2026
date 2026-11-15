import 'package:flutter/material.dart';

import '../../../routing/ruta_app.dart';
import '../../componentes/barra_navegacion.dart';
import '../../estilos/app_theme.dart';
import '../../../data/services/sesion_actual.dart';
import '../../componentes/acciones_usuario.dart';
import '../../componentes/avatar_usuario.dart';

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
    descripcion:
        'Consultá tu agenda semanal, elegí un paciente y registrá su consulta.',
    icono: Icons.calendar_month_outlined,
  ),
  otorgarPase(
    'Otorgar pase',
    RutaApp.medicoOtorgarPase,
    descripcion: 'Otorgá un pase a otra especialidad o renová uno existente.',
    icono: Icons.north_east,
  ),
  novedades(
    'Novedades',
    RutaApp.medicoNovedades,
    descripcion: 'Consultá los avisos y novedades de la institución.',
    icono: Icons.campaign_outlined,
  ),
  perfil(
    'Mi perfil',
    RutaApp.medicoPerfil,
    descripcion: 'Consultá y actualizá tu información personal.',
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

class NavbarMedico extends StatelessWidget implements PreferredSizeWidget {
  const NavbarMedico({
    super.key,
    this.seccionActual = SeccionMedico.inicio,
    this.onSeleccionar,
    this.onVerPerfil,
    this.onCerrarSesion,
    this.sesion,
  });

  final SeccionMedico seccionActual;
  final ValueChanged<SeccionMedico>? onSeleccionar;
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
              nombre: nombreParaBarra(sesion, 'Médico'),
              onVerPerfil: onVerPerfil,
              onCerrarSesion: onCerrarSesion,
              avatar: sesion == null ? null : AvatarUsuario(sesion: sesion),
              compacta: constraints.maxWidth < AppTheme.anchoMovil,
            ),
        ],
        opciones: [
          for (final seccion in SeccionMedico.values.where(
            (item) => item != SeccionMedico.perfil,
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
