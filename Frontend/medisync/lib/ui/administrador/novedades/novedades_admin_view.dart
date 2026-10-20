import 'package:flutter/material.dart';

import '../componentes_admin/seccion_admin_view.dart';
import '../navegacion/seccion_admin.dart';

class NovedadesAdminView extends StatelessWidget {
  const NovedadesAdminView({super.key});

  @override
  Widget build(BuildContext context) {
    return const SeccionAdminView(seccion: SeccionAdmin.novedades);
  }
}
