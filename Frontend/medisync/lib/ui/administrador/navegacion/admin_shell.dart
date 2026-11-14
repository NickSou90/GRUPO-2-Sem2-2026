import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/services/sesion_actual.dart';
import '../../../routing/ruta_app.dart';
import '../../componentes/panel/fondo_panel.dart';
import '../../estilos/app_theme.dart';
import '../componentes_admin/navbar_admin.dart';

class AdminShell extends StatelessWidget {
  const AdminShell({
    super.key,
    required this.seccionActual,
    required this.child,
    this.onCerrarSesion,
    this.sesion,
  });

  /// Nombre de la cuenta cuando no hay sesión iniciada (tests y demos).
  static const nombrePorDefecto = 'admin';

  final SeccionAdmin seccionActual;
  final Widget child;
  final VoidCallback? onCerrarSesion;

  /// Sesión iniciada: de ella sale el nombre que muestra la barra.
  final SesionActual? sesion;

  String get _nombreUsuario {
    final nombre = sesion?.sesion?.nombreCompleto.trim() ?? '';
    return nombre.isEmpty ? nombrePorDefecto : nombre;
  }

  @override
  Widget build(BuildContext context) {
    final pantalla = Scaffold(
      backgroundColor: AppTheme.fondo,
      appBar: NavbarAdmin(
        seccionActual: seccionActual,
        nombreUsuario: _nombreUsuario,
        onVerPerfil: () => context.goNamed(RutaApp.adminPerfil.name),
        onCerrarSesion: onCerrarSesion,
        onSeleccionar: (seccion) {
          if (seccion != seccionActual) {
            context.goNamed(seccion.ruta.name);
          }
        },
      ),
      body: FondoPanel(child: SafeArea(child: child)),
    );

    return EscalaPanel(child: pantalla);
  }
}
