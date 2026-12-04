import 'package:flutter/material.dart';

import '../../componentes/pagina_contenido.dart';
import '../navegacion/seccion_admin.dart';
import '../../../l10n/idioma_app.dart';

class SeccionAdminView extends StatelessWidget {
  const SeccionAdminView({
    super.key,
    required this.seccion,
    this.contenido,
    this.mostrarEncabezado = true,
    this.botonSubir = false,
  });

  final SeccionAdmin seccion;
  final Widget? contenido;
  final bool mostrarEncabezado;

  /// Flecha «Volver arriba» al desplazarse (listados largos).
  final bool botonSubir;

  @override
  Widget build(BuildContext context) {
    return PaginaContenido(
      titulo: seccion.texto,
      descripcion: seccion.descripcion,
      mostrarEncabezado: mostrarEncabezado,
      botonSubir: botonSubir,
      child:
          contenido ??
          Text(textosActuales.comunPendienteImplementacion),
    );
  }
}
