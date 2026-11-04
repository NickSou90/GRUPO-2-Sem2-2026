import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/ruta_app.dart';
import '../componentes_admin/navbar_admin.dart';

class AdminShell extends StatelessWidget {
  const AdminShell({
    super.key,
    required this.seccionActual,
    required this.child,
    this.onCerrarSesion,
  });

  final SeccionAdmin seccionActual;
  final Widget child;
  final VoidCallback? onCerrarSesion;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: NavbarAdmin(
        seccionActual: seccionActual,
        nombreUsuario: 'admin',
        onVerPerfil: () => context.goNamed(RutaApp.adminPerfil.name),
        onCerrarSesion: onCerrarSesion,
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
