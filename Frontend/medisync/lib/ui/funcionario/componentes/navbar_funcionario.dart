import 'package:flutter/material.dart';

import '../../../routing/ruta_app.dart';
import '../../componentes/barra_navegacion.dart';
import '../../componentes/acciones_usuario.dart';

enum SeccionFuncionario {
  inicio('Inicio', RutaApp.funcionario),
  altaTurno('Alta de turno', RutaApp.funcionarioAltaTurno),
  suspenderTurno('Suspender turno', RutaApp.funcionarioSuspenderTurno),
  emitirOrden('Emitir orden', RutaApp.funcionarioEmitirOrden),
  novedades('Novedades', RutaApp.funcionarioNovedades),
  perfil('Mi perfil', RutaApp.funcionarioPerfil);

  const SeccionFuncionario(this.texto, this.ruta);

  final String texto;
  final RutaApp ruta;
}

class NavbarFuncionario extends StatelessWidget implements PreferredSizeWidget {
  const NavbarFuncionario({
    super.key,
    this.seccionActual = SeccionFuncionario.inicio,
    this.onSeleccionar,
    this.onVerPerfil,
    this.onCerrarSesion,
  });

  final SeccionFuncionario seccionActual;
  final ValueChanged<SeccionFuncionario>? onSeleccionar;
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
            nombre: 'Funcionario',
            onVerPerfil: onVerPerfil,
            onCerrarSesion: onCerrarSesion,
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
    );
  }
}
