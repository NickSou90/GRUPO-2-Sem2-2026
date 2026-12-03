import 'package:flutter/material.dart';
import '../../../l10n/idioma_app.dart';

/// Pantallas del área de la cuenta, las mismas que ofrece el menú del
/// usuario de la barra (además de «Cerrar sesión»).
enum SeccionCuenta {
  perfil(
    icono: Icons.account_circle_outlined,
    clave: Key('menu-cuenta-perfil'),
  ),
  preferencias(icono: Icons.tune, clave: Key('menu-cuenta-preferencias')),
  seguridad(icono: Icons.lock_outline, clave: Key('menu-cuenta-seguridad'));

  const SeccionCuenta({required this.icono, required this.clave});

  /// Nombre de la pantalla, en el idioma en uso.
  String get texto => switch (this) {
    perfil => textosActuales.perfilTitulo,
    preferencias => textosActuales.preferenciasTitulo,
    seguridad => textosActuales.cuentaSeguridad,
  };

  final IconData icono;

  /// Clave de la opción en el menú de la cuenta (web y móvil).
  final Key clave;
}
