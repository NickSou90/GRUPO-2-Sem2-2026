import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/ruta_app.dart';
import '../componentes_admin/navbar_admin.dart';

class AdminShell extends StatelessWidget {
  const AdminShell({
    super.key,
    required this.seccionActual,
    required this.child,
  });

  final SeccionAdmin seccionActual;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: NavbarAdmin(
        seccionActual: seccionActual,
        // TODO: reemplazar 'admin' por el nombre del usuario obtenido al iniciar sesión.
        nombreUsuario: 'admin',
        onCerrarSesion: () {
          // Al conectar autenticación, cerrar la sesión real antes de navegar.
          context.goNamed(RutaApp.inicio.name);
        },
        onSeleccionar: (seccion) {
          if (seccion != seccionActual) {
            context.goNamed(seccion.ruta.name);
          }
        },
      ),
      body: SafeArea(child: child),
    );
  }
}
