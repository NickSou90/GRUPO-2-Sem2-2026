import 'package:flutter/material.dart';

import '../../componentes/barra_navegacion.dart';

enum SeccionMedico {
  inicio('Inicio'),
  registrarConsulta('Registrar consulta'),
  otorgarPase('Otorgar pase');

  const SeccionMedico(this.texto);

  final String texto;
}

class NavbarMedico extends StatelessWidget implements PreferredSizeWidget {
  const NavbarMedico({
    super.key,
    this.seccionActual = SeccionMedico.inicio,
    this.onSeleccionar,
  });

  final SeccionMedico seccionActual;
  final ValueChanged<SeccionMedico>? onSeleccionar;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final seleccionar = onSeleccionar;

    return BarraNavegacion(
      opciones: [
        for (final seccion in SeccionMedico.values)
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
