import 'package:flutter/material.dart';

import '../../componentes/barra_navegacion.dart';

enum SeccionFuncionario {
  inicio('Inicio'),
  altaTurno('Alta de turno'),
  suspenderTurno('Suspender turno'),
  emitirOrden('Emitir orden');

  const SeccionFuncionario(this.texto);

  final String texto;
}

class NavbarFuncionario extends StatelessWidget implements PreferredSizeWidget {
  const NavbarFuncionario({
    super.key,
    this.seccionActual = SeccionFuncionario.inicio,
    this.onSeleccionar,
  });

  final SeccionFuncionario seccionActual;
  final ValueChanged<SeccionFuncionario>? onSeleccionar;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final seleccionar = onSeleccionar;

    return BarraNavegacion(
      opciones: [
        for (final seccion in SeccionFuncionario.values)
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
