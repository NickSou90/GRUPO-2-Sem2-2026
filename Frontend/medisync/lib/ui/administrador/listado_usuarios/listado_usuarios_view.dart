import 'package:flutter/material.dart';

import '../componentes_admin/seccion_admin_view.dart';
import '../navegacion/seccion_admin.dart';

class ListadoUsuariosView extends StatelessWidget {
  const ListadoUsuariosView({super.key});

  @override
  Widget build(BuildContext context) {
    return const SeccionAdminView(seccion: SeccionAdmin.listadoUsuarios);
  }
}
