import 'package:flutter/material.dart';

import '../../componentes/pagina_contenido.dart';
import '../navegacion/seccion_admin.dart';

class SeccionAdminView extends StatelessWidget {
  const SeccionAdminView({super.key, required this.seccion, this.contenido});

  final SeccionAdmin seccion;
  final Widget? contenido;

  @override
  Widget build(BuildContext context) {
    return PaginaContenido(
      titulo: seccion.texto,
      descripcion: seccion.descripcion,
      child:
          contenido ??
          const Text('Esta funcionalidad está pendiente de implementación.'),
    );
  }
}
