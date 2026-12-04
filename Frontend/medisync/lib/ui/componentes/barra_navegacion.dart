import 'package:flutter/material.dart';

import '../estilos/app_theme.dart';
import 'acciones_usuario.dart';
import '../../l10n/idioma_app.dart';

class OpcionNavegacion {
  const OpcionNavegacion({
    required this.texto,
    this.onSeleccionar,
    this.seleccionada = false,
  });

  final String texto;
  final VoidCallback? onSeleccionar;
  final bool seleccionada;
}

/// Barra superior compartida por todos los roles.
///
/// Las opciones de navegación se muestran extendidas siempre que entren en el
/// espacio libre entre el logo y las acciones; solo cuando no entran se
/// colapsan en el menú hamburguesa. No hay umbrales de ancho fijos: se mide
/// el texto real (opciones y acciones) con la escala de texto activa.
class BarraNavegacion extends StatelessWidget implements PreferredSizeWidget {
  const BarraNavegacion({
    super.key,
    this.opciones = const [],
    this.acciones = const [],
    this.opcionesExtendidas,
    this.opcionesCompactas,
    this.anchoOpcionesExtendidas,
    this.anchoAcciones,
  }) : assert(
         (opcionesExtendidas == null) == (anchoOpcionesExtendidas == null),
         'opcionesExtendidas requiere anchoOpcionesExtendidas',
       );

  static const rutaLogo = 'assets/images/medisync_logo_barra.png';

  /// Padding horizontal (a cada lado) de un botón de navegación.
  static const paddingBoton = AppTheme.espacioSm + AppTheme.espacioXs;

  /// Margen de seguridad ante diferencias de métricas entre plataformas.
  static const holgura = AppTheme.espacioMd;

  final List<OpcionNavegacion> opciones;
  final List<Widget> acciones;

  /// Navegación extendida personalizada (por ejemplo, con submenús).
  final Widget? opcionesExtendidas;

  /// Navegación compacta personalizada, usada cuando la extendida no entra.
  final Widget? opcionesCompactas;

  /// Ancho que necesita [opcionesExtendidas] para mostrarse completa.
  final double? anchoOpcionesExtendidas;

  /// Ancho de [acciones]. Si es nulo se estima a partir de los
  /// [AccionesUsuario] presentes.
  final double? anchoAcciones;

  static const anchoLogo = 76.0;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  /// Ancho de [texto] con el estilo de navegación y la escala de texto actual.
  static double anchoTexto(BuildContext context, String texto) {
    final estilo =
        Theme.of(context).textTheme.labelLarge
            ?.merge(
              AppTheme.estiloConPaleta(context, AppTheme.textoNavegacion),
            ) ??
        AppTheme.estiloConPaleta(context, AppTheme.textoNavegacion);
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

  /// Ancho de un botón de navegación con [texto], respetando [minimo].
  static double anchoBoton(
    BuildContext context,
    String texto, {
    double minimo = 64,
  }) {
    final ancho = anchoTexto(context, texto) + paddingBoton * 2;
    return ancho < minimo ? minimo : ancho;
  }

  double _anchoMenuExtendido(BuildContext context) {
    var ancho = AppTheme.espacioSm * 2 + holgura;
    for (final opcion in opciones) {
      // TextButton de Material 3 tiene un ancho mínimo de 64.
      ancho += anchoBoton(context, opcion.texto) + AppTheme.espacioXs * 2;
    }
    return ancho;
  }

  Widget _menuCompacto() => PopupMenuButton<int>(
    tooltip: textosActuales.publicaAbrirNavegacion,
    icon: const Icon(Icons.menu),
    onSelected: (index) => opciones[index].onSeleccionar?.call(),
    itemBuilder: (context) => [
      for (var index = 0; index < opciones.length; index++)
        CheckedPopupMenuItem<int>(
          value: index,
          enabled: opciones[index].onSeleccionar != null,
          checked: opciones[index].seleccionada,
          child: Text(
            opciones[index].texto,
            style: AppTheme.estiloConPaleta(
              context,
              AppTheme.textoNavegacion,
            ),
          ),
        ),
    ],
  );

  Widget _menuExtendido(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: AppTheme.espacioSm),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final opcion in opciones)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.espacioXs),
            child: TextButton(
              onPressed: opcion.onSeleccionar,
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.paleta(context).primario,
                backgroundColor: opcion.seleccionada
                    ? AppTheme.paleta(context).primarioSuave
                    : null,
                textStyle: AppTheme.estiloConPaleta(
                  context,
                  AppTheme.textoNavegacion,
                ),
              ),
              child: Semantics(
                selected: opcion.seleccionada,
                child: Text(opcion.texto),
              ),
            ),
          ),
      ],
    ),
  );

  double _anchoAcciones(BuildContext context) {
    if (anchoAcciones != null) return anchoAcciones!;
    var ancho = 0.0;
    for (final accion in acciones) {
      if (accion is AccionesUsuario) ancho += accion.anchoEstimado(context);
    }
    return ancho;
  }

  @override
  Widget build(BuildContext context) {
    final tieneNavegacion = opciones.isNotEmpty || opcionesExtendidas != null;

    return LayoutBuilder(
      builder: (context, constraints) {
        // Espacio que ocupa la barra con las opciones extendidas: logo,
        // separación del título a ambos lados, opciones y acciones.
        final requerido =
            anchoLogo +
            NavigationToolbar.kMiddleSpacing * 2 +
            (anchoOpcionesExtendidas ?? _anchoMenuExtendido(context)) +
            _anchoAcciones(context);
        final extendida = tieneNavegacion && requerido <= constraints.maxWidth;

        return AppBar(
          automaticallyImplyLeading: false,
          centerTitle: true,
          leadingWidth: anchoLogo,
          leading: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.espacioSm,
              vertical: AppTheme.espacioXs,
            ),
            child: Image.asset(
              rutaLogo,
              key: const ValueKey('medisync-logo'),
              fit: BoxFit.contain,
              semanticLabel: 'MediSync',
            ),
          ),
          title: extendida
              ? Center(child: opcionesExtendidas ?? _menuExtendido(context))
              : const SizedBox.shrink(),
          shape: Border(
            bottom: BorderSide(color: Theme.of(context).dividerColor),
          ),
          actions: [
            if (tieneNavegacion && !extendida)
              opcionesCompactas ?? _menuCompacto(),
            ...acciones,
          ],
        );
      },
    );
  }
}
