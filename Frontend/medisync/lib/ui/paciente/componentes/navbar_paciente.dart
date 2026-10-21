import 'package:flutter/material.dart';

import '../../../routing/ruta_app.dart';
import '../../componentes/barra_navegacion.dart';
import '../../componentes/acciones_usuario.dart';

enum SeccionPaciente {
  inicio('Inicio', RutaApp.paciente),
  reservarOrden('Reservar orden', RutaApp.pacienteReservarOrden),
  historiaClinica('Historia clínica', RutaApp.pacienteHistoriaClinica),
  reservasVigentes('Reservas vigentes', RutaApp.pacienteReservasVigentes),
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
    this.onVolver,
  });

  final SeccionPaciente seccionActual;
  final ValueChanged<SeccionPaciente>? onSeleccionar;
  final VoidCallback? onVerPerfil;
  final VoidCallback? onVolver;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final seleccionar = onSeleccionar;

    return BarraNavegacion(
      acciones: [
        if (onVerPerfil != null)
          AccionesUsuario(
            nombre: 'Paciente',
            onVerPerfil: onVerPerfil,
            onVolver: onVolver,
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
    );
  }
}
