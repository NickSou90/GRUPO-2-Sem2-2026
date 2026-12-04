import 'package:flutter/material.dart';

import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';

/// Tarjeta de las pantallas de la cuenta: la [Tarjeta] de la web o, en
/// móvil, la tarjeta a ancho completo con borde y sombra de la casa (la
/// misma que usa «Mi perfil» móvil).
class TarjetaCuenta extends StatelessWidget {
  const TarjetaCuenta({super.key, required this.movil, required this.child});

  final bool movil;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!movil) return Tarjeta(child: child);
    return Container(
      padding: const EdgeInsets.all(AppTheme.espacioMd),
      decoration: BoxDecoration(
        color: AppTheme.paleta(context).superficie,
        borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
        border: Border.all(color: AppTheme.paleta(context).borde),
        boxShadow: AppTheme.sombraTarjeta,
      ),
      child: child,
    );
  }
}

/// Título de una tarjeta de la cuenta, con el estilo de cada plataforma.
class TituloTarjetaCuenta extends StatelessWidget {
  const TituloTarjetaCuenta(this.texto, {super.key, required this.movil});

  final String texto;
  final bool movil;

  @override
  Widget build(BuildContext context) => Text(
    texto,
    style: movil ? AppTheme.tituloSeccionMovil : AppTheme.tituloSeccion,
  );
}
