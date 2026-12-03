import 'package:flutter/material.dart';
import '../../../estilos/app_theme.dart';
import '../textos_iniciar_sesion.dart';
import '../../../../l10n/idioma_app.dart';

/// Cabecera del login — mock-up F1: logo 80px, «Te damos la bienvenida», subtítulo.
class CabeceraLogin extends StatelessWidget {
  const CabeceraLogin({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/images/medisync_logo.png',
          width: 80,
          height: 80,
          fit: BoxFit.contain,
          semanticLabel: context.textos.comunLogoMediSync,
        ),
        const SizedBox(height: AppTheme.espacioSm),
        Text(TextosIniciarSesion.titulo, style: AppTheme.tituloTarjetaModal),
        const SizedBox(height: AppTheme.espacioXs),
        Text(
          TextosIniciarSesion.subtitulo,
          style: AppTheme.subtituloTarjetaModal,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
