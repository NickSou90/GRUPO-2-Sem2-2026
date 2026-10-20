import 'package:flutter/material.dart';

import '../../componentes/barra_navegacion.dart';

enum SeccionAdmin {
  inicio('Inicio'),
  usuarios('Usuarios'),
  pacientes('Pacientes'),
  especialidades('Especialidades'),
  consultorios('Consultorios');

  const SeccionAdmin(this.texto);

  final String texto;
}

class NavbarAdmin extends StatelessWidget implements PreferredSizeWidget {
  const NavbarAdmin({
    super.key,
    this.seccionActual = SeccionAdmin.inicio,
    this.onSeleccionar,
  });

  final SeccionAdmin seccionActual;
  final ValueChanged<SeccionAdmin>? onSeleccionar;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final seleccionar = onSeleccionar;

    return BarraNavegacion(
      opciones: [
        for (final seccion in SeccionAdmin.values)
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
