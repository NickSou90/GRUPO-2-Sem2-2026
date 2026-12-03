import 'package:flutter/material.dart';

import '../../../../estilos/app_theme.dart';
import '../../../../../l10n/idioma_app.dart';

/// Estado vacío del historial (`#sinConsultas` del mockup): tarjeta de
/// superficie con el ícono grande de clipboard, el mensaje fuerte y la
/// línea de ayuda. Textos literales del mockup.
class EstadoVacioConsultas extends StatelessWidget {
  const EstadoVacioConsultas({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.espacioLg),
      decoration: BoxDecoration(
        color: AppTheme.paleta(context).superficie,
        borderRadius: BorderRadius.circular(AppTheme.radio),
        border: Border.all(color: AppTheme.paleta(context).borde),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // bi-clipboard2 (fs-3 text-primary).
          Icon(
            Icons.assignment,
            size: AppTheme.tamanoIconoEstadoVacio,
            color: AppTheme.paleta(context).primario,
          ),
          const SizedBox(height: AppTheme.espacioSm),
          Text(
            textosActuales.pacSinConsultasRegistradas,
            textAlign: TextAlign.center,
            style: AppTheme.estiloConPaleta(
              context,
              AppTheme.textoEstadoVacioFuerte,
            ),
          ),
          const SizedBox(height: AppTheme.espacioXs),
          Text(
            textosActuales.pacSinConsultasRegistradasDetalle,
            textAlign: TextAlign.center,
            style: AppTheme.estiloConPaleta(
              context,
              AppTheme.textoEstadoVacioMovil,
            ),
          ),
        ],
      ),
    );
  }
}
