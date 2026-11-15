import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/services/sesion_actual.dart';
import '../../../routing/ruta_app.dart';
import '../../componentes/acciones_usuario.dart';
import '../componentes_admin/navbar_admin.dart';

class AdminShell extends StatelessWidget {
  const AdminShell({
    super.key,
    required this.seccionActual,
    required this.child,
    this.onCerrarSesion,
    this.sesion,
  });

  final SeccionAdmin seccionActual;
  final Widget child;
  final VoidCallback? onCerrarSesion;
  final SesionActual? sesion;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: NavbarAdmin(
        seccionActual: seccionActual,
        nombreUsuario: nombreParaBarra(sesion, 'Administrador'),
        onVerPerfil: () => context.goNamed(RutaApp.adminPerfil.name),
        onCerrarSesion: onCerrarSesion,
        sesion: sesion,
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
