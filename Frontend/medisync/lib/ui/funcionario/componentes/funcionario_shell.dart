import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/services/sesion_actual.dart';
import '../../componentes/panel/fondo_panel.dart';
import '../../estilos/app_theme.dart';
import 'navbar_funcionario.dart';
import '../../../l10n/idioma_app.dart';

/// Marco de las pantallas del funcionario: misma barra, fondo y escala que
/// el panel del administrador.
class FuncionarioShell extends StatelessWidget {
  const FuncionarioShell({
    super.key,
    required this.seccionActual,
    required this.child,
    this.onCerrarSesion,
    this.sesion,
  });

  /// Nombre de la cuenta cuando no hay sesión iniciada (tests y demos).
  static String get nombrePorDefecto => textosActuales.rolFuncionario;

  final SeccionFuncionario seccionActual;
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
    return EscalaPanel(
      child: Scaffold(
        backgroundColor: AppTheme.paleta(context).fondo,
        appBar: NavbarFuncionario(
          seccionActual: seccionActual,
          nombreUsuario: _nombreUsuario,
          onSeleccionar: (seccion) => context.goNamed(seccion.ruta.name),
          onAbrirCuenta: (cuenta) => context.goNamed(
            SeccionFuncionario.deCuenta(cuenta).ruta.name,
          ),
          onCerrarSesion: onCerrarSesion,
          sesion: sesion,
        ),
        body: FondoPanel(child: SafeArea(child: child)),
      ),
    );
  }
}
