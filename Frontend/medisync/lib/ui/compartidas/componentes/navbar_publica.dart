import 'package:flutter/material.dart';

import '../../componentes/barra_navegacion.dart';
import '../../estilos/app_theme.dart';
import '../../estilos/tema_inicio.dart';
import '../../../l10n/idioma_app.dart';

enum SeccionPublica {
  inicio,
  novedades;

  /// Nombre del enlace, en el idioma en uso.
  String get texto => switch (this) {
    inicio => textosActuales.publicaInicio,
    novedades => textosActuales.novedadesTitulo,
  };
}

/// Barra de la pantalla pública (antes de iniciar sesión).
///
/// Sigue las proporciones del mockup: logo a la izquierda y, a la derecha y
/// juntos, los enlaces «Inicio» / «Novedades» y la píldora «Contacto», todo
/// dentro del ancho del contenido. Si los enlaces no entran (pantallas
/// angostas), pasan al menú hamburguesa y la píldora queda visible.
///
/// La píldora «Contacto» ejecuta [onContacto] (el router abre la pantalla
/// `/contacto`); sin acción, avisa «Próximamente».
class NavbarPublica extends StatelessWidget implements PreferredSizeWidget {
  const NavbarPublica({
    super.key,
    this.onSeleccionar,
    this.seccionActual = SeccionPublica.inicio,
    this.onContacto,
  });

  static String get textoContacto => textosActuales.publicaContacto;
  static String get avisoPendiente => textosActuales.comunProximamente;

  /// Margen de seguridad ante diferencias de métricas entre plataformas.
  static const _holgura = AppTheme.espacioMd;

  final ValueChanged<SeccionPublica>? onSeleccionar;
  final SeccionPublica seccionActual;

  /// Acción de «Contacto». Sin valor, muestra el aviso «Próximamente».
  final VoidCallback? onContacto;

  @override
  Size get preferredSize => const Size.fromHeight(AppTheme.altoBarraPublica);

  static double _anchoTexto(
    BuildContext context,
    String texto,
    TextStyle estilo,
  ) {
    final pintor = TextPainter(
      text: TextSpan(text: texto, style: estilo),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final ancho = pintor.width;
    pintor.dispose();
    return ancho;
  }

  double _anchoEnlaces(BuildContext context) {
    var ancho = 0.0;
    for (final seccion in SeccionPublica.values) {
      ancho +=
          _anchoTexto(
            context,
            seccion.texto,
            AppTheme.estiloConPaleta(
              context,
              AppTheme.textoNavegacionPublicaActiva,
            ),
          ) +
          AppTheme.paddingEnlaceBarraPublica * 2;
    }
    return ancho;
  }

  double _anchoPildora(BuildContext context) =>
      _anchoTexto(context, textoContacto, AppTheme.textoPildoraBarraPublica) +
      AppTheme.paddingPildoraBarraPublica * 2;

  void _contacto(BuildContext context) {
    final accion = onContacto;
    if (accion != null) {
      accion();
      return;
    }
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(avisoPendiente)));
  }

  Widget _enlace(BuildContext context, SeccionPublica seccion) {
    final paleta = AppTheme.paleta(context);
    final seleccionar = onSeleccionar;
    final activa = seccion == seccionActual;
    return TextButton(
      onPressed: seleccionar == null ? null : () => seleccionar(seccion),
      style: TextButton.styleFrom(
        foregroundColor: activa
            ? paleta.acentoPublicoOscuro
            : paleta.texto,
        minimumSize: const Size(0, AppTheme.altoPildoraBarraPublica),
        padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.paddingEnlaceBarraPublica,
        ),
        textStyle: activa
            ? AppTheme.estiloConPaleta(
                context,
                AppTheme.textoNavegacionPublicaActiva,
              )
            : AppTheme.estiloConPaleta(
                context,
                AppTheme.textoNavegacionPublica,
              ),
      ),
      child: Semantics(
        selected: activa,
        child: Text(seccion.texto, maxLines: 1),
      ),
    );
  }

  Widget _menuCompacto(BuildContext context) => PopupMenuButton<int>(
    tooltip: context.textos.publicaAbrirNavegacion,
    icon: Icon(Icons.menu, color: AppTheme.paleta(context).texto),
    onSelected: (indice) => onSeleccionar?.call(SeccionPublica.values[indice]),
    itemBuilder: (context) => [
      for (var i = 0; i < SeccionPublica.values.length; i++)
        CheckedPopupMenuItem<int>(
          value: i,
          enabled: onSeleccionar != null,
          checked: SeccionPublica.values[i] == seccionActual,
          child: Text(
            SeccionPublica.values[i].texto,
            style: AppTheme.textoNavegacionPublica.copyWith(
              color: AppTheme.paleta(context).texto,
            ),
          ),
        ),
    ],
  );

  Widget _pildora(BuildContext context) {
    final paleta = AppTheme.paleta(context);
    final oscuro = Theme.of(context).brightness == Brightness.dark;
    return FilledButton(
      onPressed: () => _contacto(context),
      style: FilledButton.styleFrom(
        backgroundColor: paleta.fondoHero,
        foregroundColor: oscuro ? paleta.texto : AppTheme.paleta(context).superficie,
        minimumSize: const Size(0, AppTheme.altoPildoraBarraPublica),
        padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.paddingPildoraBarraPublica,
        ),
        shape: const StadiumBorder(),
        textStyle: AppTheme.textoPildoraBarraPublica,
      ),
      child: Text(textoContacto, maxLines: 1),
    );
  }

  @override
  Widget build(BuildContext context) {
    final paleta = AppTheme.paleta(context);
    final oscuro = Theme.of(context).brightness == Brightness.dark;
    final logo = Image.asset(
      BarraNavegacion.rutaLogo,
      key: const ValueKey('medisync-logo'),
      fit: BoxFit.contain,
      alignment: Alignment.centerLeft,
      semanticLabel: 'MediSync',
    );
    return Material(
      color: paleta.superficie,
      child: SafeArea(
        bottom: false,
        child: Container(
          height: AppTheme.altoBarraPublica,
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: paleta.borde)),
          ),
          child: LayoutBuilder(
            builder: (context, exterior) {
              final margen = exterior.maxWidth < AppTheme.anchoTarjetaCompacta
                  ? AppTheme.espacioMd
                  : AppTheme.espacioLg;
              return Center(
                child: SizedBox(
                  width: AppTheme.anchoContenidoPublico(exterior.maxWidth),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: margen),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final requerido =
                            AppTheme.anchoLogoBarraPublica +
                            _anchoEnlaces(context) +
                            AppTheme.paddingEnlaceBarraPublica +
                            AppTheme.altoTapMinimo +
                            AppTheme.paddingEnlaceBarraPublica +
                            _anchoPildora(context) +
                            _holgura;
                        final extendida = requerido <= constraints.maxWidth;

                        return Row(
                          children: [
                            // El logo toma el espacio libre completo: así los
                            // botones quedan siempre pegados a la derecha.
                            Expanded(
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: SizedBox(
                                  width: AppTheme.anchoLogoBarraPublica,
                                  height:
                                      AppTheme.altoBarraPublica -
                                      AppTheme.espacioSm * 2,
                                  child: oscuro
                                      ? ColorFiltered(
                                          colorFilter: ColorFilter.mode(
                                            paleta.acentoPublicoOscuro,
                                            BlendMode.srcIn,
                                          ),
                                          child: logo,
                                        )
                                      : logo,
                                ),
                              ),
                            ),
                            if (extendida)
                              for (final seccion in SeccionPublica.values)
                                _enlace(context, seccion)
                            else
                              _menuCompacto(context),
                            const SizedBox(
                              width: AppTheme.paddingEnlaceBarraPublica,
                            ),
                            const SelectorTemaInicio(compacto: true),
                            _pildora(context),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
