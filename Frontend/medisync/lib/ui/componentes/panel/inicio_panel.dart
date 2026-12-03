import 'package:flutter/material.dart';

import '../../estilos/app_theme.dart';
import '../../../l10n/idioma_app.dart';

/// Inicio de un panel por rol: título, subtítulo, fila de [indicadores] y
/// grilla de [modulos] («Acceder →»). Las columnas se adaptan al ancho.
/// Opcionalmente, [pie] se muestra debajo de los módulos.
class InicioPanel extends StatelessWidget {
  const InicioPanel({
    super.key,
    required this.titulo,
    required this.subtitulo,
    required this.indicadores,
    required this.modulos,
    this.accionCabecera,
    this.pie,
  });

  final String titulo;
  final String subtitulo;
  final List<Widget> indicadores;
  final List<Widget> modulos;
  final Widget? accionCabecera;
  final Widget? pie;

  /// Valor que se muestra mientras carga o si un total no está disponible.
  static const sinValor = '—';

  /// Formato con separador de miles (1.250); `null` → [sinValor].
  static String formatear(int? valor) {
    if (valor == null) return sinValor;
    final digitos = valor.toString();
    final partes = <String>[];
    for (var fin = digitos.length; fin > 0; fin -= 3) {
      partes.insert(0, digitos.substring(fin - 3 < 0 ? 0 : fin - 3, fin));
    }
    return partes.join('.');
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: SingleChildScrollView(
        primary: false,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppTheme.anchoInicioAdmin,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final paleta = AppTheme.paleta(context);
              final ancho = constraints.maxWidth;
              final compacta = ancho < AppTheme.anchoTarjetaCompacta;
              final margen = compacta ? AppTheme.espacioMd : AppTheme.espacioLg;
              final anchoUtil = ancho - margen * 2;
              final columnasIndicadores =
                  anchoUtil >= AppTheme.anchoIndicadoresCuatroColumnas
                  ? 4
                  : (compacta ? 1 : 2);
              final columnasModulos =
                  anchoUtil >= AppTheme.anchoModulosTresColumnas
                  ? 3
                  : (anchoUtil >= AppTheme.anchoModulosDosColumnas ? 2 : 1);

              return Padding(
                padding: EdgeInsets.fromLTRB(
                  margen,
                  AppTheme.espacioXl,
                  margen,
                  AppTheme.espacioXl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                titulo,
                                style:
                                    (compacta
                                            ? AppTheme.tituloContactoCompacto
                                            : AppTheme.tituloInicioAdmin)
                                        .copyWith(color: paleta.texto),
                              ),
                              const SizedBox(height: AppTheme.espacioXs),
                              Text(
                                subtitulo,
                                style: AppTheme.subtituloTarjetaModal.copyWith(
                                  color: paleta.textoSecundario,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (accionCabecera != null) ...[
                          const SizedBox(width: AppTheme.espacioSm),
                          accionCabecera!,
                        ],
                      ],
                    ),
                    if (indicadores.isNotEmpty) ...[
                      const SizedBox(height: AppTheme.espacioLg),
                      GrillaPanel(
                        columnas: columnasIndicadores,
                        separacion: AppTheme.espacioMd,
                        children: indicadores,
                      ),
                    ],
                    const SizedBox(height: AppTheme.espacioLg),
                    GrillaPanel(
                      columnas: columnasModulos,
                      separacion: AppTheme.espacioLg,
                      children: modulos,
                    ),
                    if (pie case final pie?) ...[
                      const SizedBox(height: AppTheme.espacioXl),
                      pie,
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Filas de [columnas] elementos del mismo alto (el del más alto de la
/// fila), sin alturas fijas: el texto nunca desborda.
class GrillaPanel extends StatelessWidget {
  const GrillaPanel({
    super.key,
    required this.columnas,
    required this.separacion,
    required this.children,
  });

  final int columnas;
  final double separacion;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final filas = <Widget>[];
    for (var inicio = 0; inicio < children.length; inicio += columnas) {
      if (filas.isNotEmpty) filas.add(SizedBox(height: separacion));
      filas.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = inicio; i < inicio + columnas; i++) ...[
                if (i > inicio) SizedBox(width: separacion),
                Expanded(
                  child: i < children.length
                      ? children[i]
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: filas,
    );
  }
}

class IndicadorPanel extends StatelessWidget {
  const IndicadorPanel({
    super.key,
    required this.icono,
    required this.etiqueta,
    required this.valor,
    required this.fondoIcono,
    required this.colorIcono,
    this.onTap,
  });

  final IconData icono;
  final String etiqueta;
  final String valor;
  final Color fondoIcono;
  final Color colorIcono;

  /// Si se pasa, el indicador es tocable (lleva al detalle) y muestra una
  /// flecha.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tocar = onTap;
    final tarjeta = _tarjeta(context);
    return Semantics(
      container: true,
      button: tocar != null,
      label: '$etiqueta $valor',
      excludeSemantics: true,
      // `Ink` se pinta sobre el `Material` más cercano: tiene que ser uno
      // propio. Si no, se pinta en el del shell (que sobrevive al cambio de
      // pantalla) y la tarjeta queda flotando sobre la pantalla siguiente.
      child: Material(
        type: MaterialType.transparency,
        child: tocar == null
            ? tarjeta
            : InkWell(
                borderRadius: BorderRadius.circular(
                  AppTheme.radioIndicadorAdmin,
                ),
                onTap: tocar,
                child: tarjeta,
              ),
      ),
    );
  }

  Widget _tarjeta(BuildContext context) {
    final paleta = AppTheme.paleta(context);
    return Ink(
      padding: const EdgeInsets.all(AppTheme.espacioSm + AppTheme.espacioXs),
      decoration: BoxDecoration(
        color: paleta.superficie,
        borderRadius: BorderRadius.circular(AppTheme.radioIndicadorAdmin),
        border: Border.all(color: paleta.borde),
        boxShadow: AppTheme.sombraTarjeta,
      ),
      child: Row(
        children: [
          Container(
            width: AppTheme.ladoIconoIndicadorAdmin,
            height: AppTheme.ladoIconoIndicadorAdmin,
            decoration: BoxDecoration(
              color: fondoIcono,
              borderRadius: BorderRadius.circular(AppTheme.radio),
            ),
            child: Icon(icono, color: colorIcono, size: 22),
          ),
          const SizedBox(width: AppTheme.espacioSm + AppTheme.espacioXs),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  etiqueta,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.etiquetaIndicadorAdmin.copyWith(
                    color: paleta.textoSecundario,
                  ),
                ),
                const SizedBox(height: AppTheme.espacioXs / 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    valor,
                    style: AppTheme.valorIndicadorAdmin.copyWith(
                      color: paleta.texto,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (onTap != null)
            Icon(Icons.chevron_right, color: paleta.textoSecundario),
        ],
      ),
    );
  }
}

class TarjetaModuloPanel extends StatelessWidget {
  const TarjetaModuloPanel({
    super.key,
    required this.titulo,
    required this.descripcion,
    required this.icono,
    required this.color,
    required this.onAcceder,
  });

  final String titulo;
  final String descripcion;
  final IconData icono;
  final Color color;
  final VoidCallback onAcceder;

  @override
  Widget build(BuildContext context) {
    final paleta = AppTheme.paleta(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radioIndicadorAdmin),
        boxShadow: AppTheme.sombraTarjeta,
      ),
      child: Card(
        margin: EdgeInsets.zero,
        elevation: 0,
        color: paleta.superficie,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radioIndicadorAdmin),
          side: BorderSide(color: paleta.borde),
        ),
        child: InkWell(
          onTap: onAcceder,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppTheme.altoTarjetaModuloAdmin,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppTheme.espacioMd + 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: AppTheme.ladoIconoModuloAdmin,
                    height: AppTheme.ladoIconoModuloAdmin,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      icono,
                      color: AppTheme.paleta(context).superficie,
                      size: AppTheme.iconoTamanoModuloAdmin,
                    ),
                  ),
                  const SizedBox(width: AppTheme.espacioMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          titulo,
                          style: AppTheme.tituloModuloAdmin.copyWith(
                            color: paleta.texto,
                          ),
                        ),
                        const SizedBox(height: AppTheme.espacioSm),
                        Text(
                          descripcion,
                          style: AppTheme.descripcionModuloAdmin.copyWith(
                            color: paleta.textoSecundario,
                          ),
                        ),
                        const SizedBox(height: AppTheme.espacioMd),
                        // «Acceder» queda al pie: alineado en toda la fila.
                        const Spacer(),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              context.textos.comunAcceder,
                              style: AppTheme.accesoModuloAdmin.copyWith(
                                color: paleta.primario,
                              ),
                            ),
                            const SizedBox(width: AppTheme.espacioXs),
                            Icon(
                              Icons.arrow_forward,
                              size: 16,
                              color: paleta.primario,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
