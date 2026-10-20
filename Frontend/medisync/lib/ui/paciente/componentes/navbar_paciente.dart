import 'package:flutter/material.dart';

import '../../componentes/barra_navegacion.dart';

enum SeccionPaciente {
  inicio('Inicio'),
  reservarOrden('Reservar orden'),
  historiaClinica('Historia clínica');

  const SeccionPaciente(this.texto);

  final String texto;
}

class NavbarPaciente extends StatelessWidget implements PreferredSizeWidget {
  const NavbarPaciente({
    super.key,
    this.seccionActual = SeccionPaciente.inicio,
    this.onSeleccionar,
  });

  final SeccionPaciente seccionActual;
  final ValueChanged<SeccionPaciente>? onSeleccionar;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final seleccionar = onSeleccionar;

    return BarraNavegacion(
      opciones: [
        for (final seccion in SeccionPaciente.values)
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
