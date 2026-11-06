import 'package:flutter/material.dart';

import '../estilos/app_theme.dart';

/// Tipos de banner (equivalente a los `alert-*` del mock-up).
enum TipoBanner { error, exito, informacion }

/// Banner de aviso reutilizable — CONTRATO CONGELADO CU 4.1/4.2.
/// Se usa para mostrar mensajes de éxito, error (`mensajeDeBackend` del
/// `ApiError`) o información, sin exponer JSON crudo ni stack traces (RNF-09).
class BannerMensaje extends StatelessWidget {
  const BannerMensaje({super.key, required this.tipo, required this.texto});

  final TipoBanner tipo;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final Color fondo;
    final Color frente;
    final IconData icono;
    switch (tipo) {
      case TipoBanner.error:
        fondo = esquema.errorContainer;
        frente = esquema.onErrorContainer;
        icono = Icons.error_outline;
      case TipoBanner.exito:
        fondo = const Color(0xFFEDF8F0);
        frente = AppTheme.exito;
        icono = Icons.check_circle_outline;
      case TipoBanner.informacion:
        fondo = AppTheme.primarioSuave;
        frente = AppTheme.informacion;
        icono = Icons.info_outline;
    }

    return Material(
      color: fondo,
      borderRadius: BorderRadius.circular(AppTheme.radioCampo),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.espacioMd),
        child: Row(
          children: [
            Icon(icono, color: frente),
            const SizedBox(width: AppTheme.espacioSm),
            Expanded(
              child: Text(texto, style: TextStyle(color: frente)),
            ),
          ],
        ),
      ),
    );
  }
}
