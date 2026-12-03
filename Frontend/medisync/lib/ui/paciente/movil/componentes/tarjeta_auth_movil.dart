import 'package:flutter/material.dart';

import '../../../estilos/app_theme.dart';
import '../../../../l10n/idioma_app.dart';

/// Tarjeta de acceso sin sesión en ancho máx. 414px
/// (`.msmov-auth-card` del mockup de componentes, F2): superficie blanca con
/// borde `borde`, radio de tarjeta y sombra suave.
///
/// Es versátil (child-based): slots opcionales de logo/título/subtítulo,
/// un [child] libre para los campos del formulario (lo construye cada plan,
/// p. ej. plan 1 con su formulario de inicio de sesión) y un botón primario
/// opcional en el pie.
class TarjetaAuthMovil extends StatelessWidget {
  const TarjetaAuthMovil({
    super.key,
    this.titulo,
    this.subtitulo,
    required this.child,
    this.textoAccionPrincipal,
    this.onAccionPrincipal,
    this.mostrarLogo = true,
  });

  final String? titulo;
  final String? subtitulo;
  final Widget child;

  /// Etiqueta del botón primario del pie (si se pasa, se muestra).
  final String? textoAccionPrincipal;
  final VoidCallback? onAccionPrincipal;

  /// Muestra el logo institucional centrado arriba (como en la página auth).
  final bool mostrarLogo;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: AppTheme.anchoTarjetaAuthMovil),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppTheme.espacioLg),
        decoration: BoxDecoration(
          color: AppTheme.paleta(context).superficie,
          borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
          border: Border.all(color: AppTheme.paleta(context).borde),
          boxShadow: AppTheme.sombraTarjeta,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (mostrarLogo) ...[
              Align(
                child: Image.asset(
                  'assets/images/medisync_logo.png',
                  key: const ValueKey('medisync-logo-auth'),
                  width: AppTheme.tamanoLogoTarjetaAuth,
                  height: AppTheme.tamanoLogoTarjetaAuth,
                  fit: BoxFit.contain,
                  semanticLabel: textosActuales.comunLogoMediSync,
                ),
              ),
              const SizedBox(height: AppTheme.espacioMd),
            ],
            if (titulo != null)
              Text(
                titulo!,
                textAlign: TextAlign.center,
                style: AppTheme.tituloTarjetaModal,
              ),
            if (subtitulo != null)
              Padding(
                padding: const EdgeInsets.only(top: AppTheme.espacioSm),
                child: Text(
                  subtitulo!,
                  textAlign: TextAlign.center,
                  style: AppTheme.subtituloTarjetaModal,
                ),
              ),
            Padding(
              padding: EdgeInsets.only(
                top: titulo != null || subtitulo != null
                    ? AppTheme.espacioMd
                    : 0,
              ),
              child: child,
            ),
            if (textoAccionPrincipal != null)
              Padding(
                padding: const EdgeInsets.only(top: AppTheme.espacioLg),
                child: FilledButton(
                  onPressed: onAccionPrincipal,
                  child: Text(textoAccionPrincipal!),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
