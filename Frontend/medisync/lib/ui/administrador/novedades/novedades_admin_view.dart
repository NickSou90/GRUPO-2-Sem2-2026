import 'package:flutter/material.dart';

import '../../compartidas/novedades/lista_novedades.dart';
import '../../compartidas/novedades/novedades_view_model.dart';
import '../componentes_admin/seccion_admin_view.dart';
import '../navegacion/seccion_admin.dart';

class NovedadesAdminView extends StatelessWidget {
  const NovedadesAdminView({super.key, this.modelo});

  final NovedadesViewModel? modelo;

  @override
  Widget build(BuildContext context) {
    return SeccionAdminView(
      seccion: SeccionAdmin.novedades,
      contenido: ListaNovedades(modelo: modelo),
    );
  }
}
