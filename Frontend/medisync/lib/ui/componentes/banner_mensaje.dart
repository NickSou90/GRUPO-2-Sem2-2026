import 'package:flutter/material.dart';

import '../estilos/app_theme.dart';
import 'mostrar_al_aparecer.dart';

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
        fondo = esquema.tertiaryContainer;
        frente = esquema.onTertiaryContainer;
        icono = Icons.check_circle_outline;
      case TipoBanner.informacion:
        fondo = esquema.secondaryContainer;
        frente = esquema.onSecondaryContainer;
        icono = Icons.info_outline;
    }

    // Éxito y error aparecen por una acción (p. ej. confirmar): la pantalla
    // se desplaza hasta el mensaje para que no pase desapercibido.
    return MostrarAlAparecer(
      clave: (tipo, texto),
      activo: tipo != TipoBanner.informacion,
      child: _contenido(fondo, frente, icono),
    );
  }

  Widget _contenido(Color fondo, Color frente, IconData icono) {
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
