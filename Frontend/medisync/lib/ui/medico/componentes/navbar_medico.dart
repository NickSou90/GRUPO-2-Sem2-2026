import 'package:flutter/material.dart';

import '../../../routing/ruta_app.dart';
import '../../componentes/barra_navegacion.dart';
import '../../componentes/acciones_usuario.dart';

enum SeccionMedico {
  inicio('Inicio', RutaApp.medico),
  registrarConsulta('Registrar consulta', RutaApp.medicoRegistrarConsulta),
  otorgarPase('Otorgar pase', RutaApp.medicoOtorgarPase),
  turnos('Mis turnos', RutaApp.medicoTurnos),
  novedades('Novedades', RutaApp.medicoNovedades),
  perfil('Mi perfil', RutaApp.medicoPerfil);

  const SeccionMedico(this.texto, this.ruta);

  final String texto;
  final RutaApp ruta;
}

class NavbarMedico extends StatelessWidget implements PreferredSizeWidget {
  const NavbarMedico({
    super.key,
    this.seccionActual = SeccionMedico.inicio,
    this.onSeleccionar,
    this.onVerPerfil,
    this.onCerrarSesion,
  });

  final SeccionMedico seccionActual;
  final ValueChanged<SeccionMedico>? onSeleccionar;
  final VoidCallback? onVerPerfil;
  final VoidCallback? onCerrarSesion;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final seleccionar = onSeleccionar;

    return BarraNavegacion(
      acciones: [
        if (onVerPerfil != null)
          AccionesUsuario(
            nombre: 'Médico',
            onVerPerfil: onVerPerfil,
            onCerrarSesion: onCerrarSesion,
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
    );
  }
}
