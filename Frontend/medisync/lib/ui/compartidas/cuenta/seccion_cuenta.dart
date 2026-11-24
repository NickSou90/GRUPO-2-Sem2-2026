import 'package:flutter/material.dart';

/// Pantallas del área de la cuenta, las mismas que ofrece el menú del
/// usuario de la barra (además de «Cerrar sesión»).
enum SeccionCuenta {
  perfil(
    texto: 'Mi perfil',
    icono: Icons.account_circle_outlined,
    clave: Key('menu-cuenta-perfil'),
  ),
  preferencias(
    texto: 'Preferencias',
    icono: Icons.tune,
    clave: Key('menu-cuenta-preferencias'),
  ),
  seguridad(
    texto: 'Seguridad',
    icono: Icons.lock_outline,
    clave: Key('menu-cuenta-seguridad'),
  );

  const SeccionCuenta({
    required this.texto,
    required this.icono,
    required this.clave,
  });

  final String texto;
  final IconData icono;

  /// Clave de la opción en el menú de la cuenta (web y móvil).
  final Key clave;
}
