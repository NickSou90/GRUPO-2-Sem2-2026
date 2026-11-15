import 'package:flutter/material.dart';

import '../../../routing/ruta_app.dart';
import '../../componentes/barra_navegacion.dart';
import '../../estilos/app_theme.dart';
import '../../../data/services/sesion_actual.dart';
import '../../componentes/acciones_usuario.dart';
import '../../componentes/avatar_usuario.dart';

enum SeccionPaciente {
  inicio('Inicio', RutaApp.paciente),
  reservarOrden('Reservar orden', RutaApp.pacienteReservarOrden),
  historiaClinica('Historia clínica', RutaApp.pacienteHistoriaClinica),
  // D1 (plan RF-10 web): SOLO la etiqueta cambia («Reservas»): el id del
  // enum, la ruta `/paciente/reservas-vigentes` y los deep links quedan
  // congelados (deuda de rename §9.2 del plan).
  reservasVigentes('Reservas', RutaApp.pacienteReservasVigentes),
  perfil('Mi perfil', RutaApp.pacientePerfil);

  const SeccionPaciente(this.texto, this.ruta);

  final String texto;
  final RutaApp ruta;
}

class NavbarPaciente extends StatelessWidget implements PreferredSizeWidget {
  const NavbarPaciente({
    super.key,
    this.seccionActual = SeccionPaciente.inicio,
    this.onSeleccionar,
    this.onVerPerfil,
    this.onCerrarSesion,
    this.sesion,
  });

  final SeccionPaciente seccionActual;
  final ValueChanged<SeccionPaciente>? onSeleccionar;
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
              nombre: nombreParaBarra(sesion, 'Paciente'),
              onVerPerfil: onVerPerfil,
              onCerrarSesion: onCerrarSesion,
              avatar: sesion == null ? null : AvatarUsuario(sesion: sesion),
              compacta: constraints.maxWidth < AppTheme.anchoMovil,
            ),
        ],
        opciones: [
          for (final seccion in SeccionPaciente.values.where(
            (item) => item != SeccionPaciente.perfil,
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
