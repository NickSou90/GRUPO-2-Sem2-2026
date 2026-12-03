import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/services/sesion_actual.dart';
import '../../componentes/acciones_usuario.dart';
import '../../componentes/panel/fondo_panel.dart';
import '../../estilos/app_theme.dart';
import '../componentes_admin/navbar_admin.dart';
import '../../../l10n/idioma_app.dart';

class AdminShell extends StatelessWidget {
  const AdminShell({
    super.key,
    required this.seccionActual,
    required this.child,
    this.onCerrarSesion,
    this.sesion,
  });

  /// Nombre de la cuenta cuando no hay sesión iniciada (tests y demos).
  static String get nombrePorDefecto => textosActuales.rolAdministrador;

  final SeccionAdmin seccionActual;
  final Widget child;
  final VoidCallback? onCerrarSesion;

  /// Sesión iniciada: de ella salen el nombre y la foto que muestra la barra.
  final SesionActual? sesion;

  @override
  Widget build(BuildContext context) {
    final pantalla = Scaffold(
      backgroundColor: AppTheme.paleta(context).fondo,
      appBar: NavbarAdmin(
        seccionActual: seccionActual,
        nombreUsuario: nombreParaBarra(sesion, nombrePorDefecto),
        onAbrirCuenta: (cuenta) =>
            context.goNamed(SeccionAdmin.deCuenta(cuenta).ruta.name),
        onCerrarSesion: onCerrarSesion,
        sesion: sesion,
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
