import 'package:flutter/material.dart';

import '../../../estilos/app_theme.dart';
import '../../../../l10n/idioma_app.dart';

/// Cabecera compacta del shell móvil (`.msmov-header` del mockup, F2):
/// fondo `primarioSuave`, borde inferior `borde` y marca con logo + "mediSync".
///
/// Los slots `eyebrow`, `titulo`, `saludo` y `subtitulo` son opcionales y
/// se apilan debajo de la marca en ese orden. El eyebrow se muestra en
/// mayúsculas (el mockup usa `text-transform: uppercase`).
class CabeceraMovil extends StatelessWidget {
  const CabeceraMovil({
    super.key,
    this.eyebrow,
    this.titulo,
    this.saludo,
    this.subtitulo,
    this.accion,
  });

  /// Etiqueta pequeña en mayúsculas (p. ej. "Portal del paciente").
  final String? eyebrow;

  /// Título de la pantalla (cuando no hay saludo).
  final String? titulo;

  /// Saludo del portal (p. ej. "Hola, Romina").
  final String? saludo;

  /// Línea explicativa bajo el título o saludo.
  final String? subtitulo;

  /// Widget a la derecha de la marca (p. ej. el avatar del usuario).
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    final paleta = AppTheme.paleta(context);
    final oscuro = Theme.of(context).brightness == Brightness.dark;
    final logo = Image.asset(
      'assets/images/medisync_logo.png',
      key: const ValueKey('medisync-logo'),
      width: AppTheme.tamanoLogoMovil,
      height: AppTheme.tamanoLogoMovil,
      fit: BoxFit.contain,
      semanticLabel: textosActuales.comunLogoMediSync,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: paleta.primarioSuave,
        border: Border(bottom: BorderSide(color: paleta.borde)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.espacioMd,
          AppTheme.paddingCabeceraVertical,
          AppTheme.espacioMd,
          AppTheme.paddingCabeceraVertical,
        ),
        child: SizedBox(
          // `double.infinity` en el cross axis: con constraints "sueltas"
          // (SafeArea/Padding del shell) un Column contrae su ancho al del
          // hijo más ancho y la franja de la cabecera no llega a los bordes.
          width: double.infinity,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  oscuro
                      ? ColorFiltered(
                          colorFilter: ColorFilter.mode(
                            paleta.primario,
                            BlendMode.srcIn,
                          ),
                          child: logo,
                        )
                      : logo,
                  const SizedBox(width: AppTheme.espacioSm),
                  Text(
                    'MediSync',
                    style: AppTheme.textoMarcaMovil.copyWith(
                      color: paleta.primario,
                    ),
                  ),
                  if (accion != null) ...[const Spacer(), accion!],
                ],
              ),
              if (eyebrow != null)
                Padding(
                  padding: const EdgeInsets.only(
                    top: AppTheme.separacionEyebrowCabecera,
                  ),
                  child: Text(
                    eyebrow!.toUpperCase(),
                    style: AppTheme.textoEyebrowMovil.copyWith(
                      color: paleta.textoSecundario,
                    ),
                  ),
                ),
              if (saludo != null)
                Text(
                  saludo!,
                  style: AppTheme.saludoMovil.copyWith(color: paleta.texto),
                ),
              if (titulo != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppTheme.espacioSm),
                  child: Text(
                    titulo!,
                    style: AppTheme.tituloPaginaMovil.copyWith(
                      color: paleta.texto,
                    ),
                  ),
                ),
              if (subtitulo != null)
                Padding(
                  padding: const EdgeInsets.only(
                    top: AppTheme.separacionSubtituloCabecera,
                  ),
                  child: Text(
                    subtitulo!,
                    style: AppTheme.subtituloCabeceraMovil.copyWith(
                      color: paleta.textoSecundario,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
