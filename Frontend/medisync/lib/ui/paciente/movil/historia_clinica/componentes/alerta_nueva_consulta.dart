import 'package:flutter/material.dart';

import '../../../../../ui/estilos/app_theme.dart';
import '../../../../../l10n/idioma_app.dart';

/// Alerta info de "nueva consulta registrada" (`#alertNotificaciones` del
/// mockup, role=status): campana + título fuerte + el mensaje de la
/// notificación ya leída. Se muestra UNA sola vez por SESIÓN (la bandera
/// vive en el `ConsultasRepoMock`): los remontajes y el cambio de tabs no
/// la repiten.
class AlertaNuevaConsulta extends StatelessWidget {
  const AlertaNuevaConsulta({super.key, required this.mensaje});

  final String mensaje;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Container(
      // .alert.alert-info: fondo/borde tenue de información + padding x2.
      padding: const EdgeInsets.all(AppTheme.espacioMd),
      decoration: BoxDecoration(
        color: esquema.secondaryContainer,
        borderRadius: BorderRadius.circular(AppTheme.radio),
        border: Border.all(color: esquema.outline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // bi-bell-fill
          Icon(
            Icons.notifications,
            size: AppTheme.iconoTamanoTab,
            color: esquema.onSecondaryContainer,
          ),
          const SizedBox(width: AppTheme.espacioAcceso),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  textosActuales.pacNuevaConsultaRegistrada,
                  style: AppTheme.textoTitularAlertInformacion.copyWith(
                    color: esquema.onSecondaryContainer,
                  ),
                ),
                Text(
                  mensaje,
                  style: AppTheme.textoMensajeAlertInformacion.copyWith(
                    color: esquema.onSecondaryContainer,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
