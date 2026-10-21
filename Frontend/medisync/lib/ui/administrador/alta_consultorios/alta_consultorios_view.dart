import 'package:flutter/material.dart';

import '../componentes_admin/alta_admin.dart';
import '../navegacion/seccion_admin.dart';

class AltaConsultoriosView extends StatelessWidget {
  const AltaConsultoriosView({super.key});

  @override
  Widget build(BuildContext context) {
    return const AltaAdmin(seccion: SeccionAdmin.altaConsultorios);
  }
}
