import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../domain/models/estadisticas_porcentajes.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import '../../../l10n/idioma_app.dart';

/// Colores categóricos de los gráficos de torta, en orden fijo (validados en
/// conjunto para daltonismo; los que tienen poco contraste sobre blanco se
/// compensan con la leyenda, que siempre muestra cantidad y porcentaje).
abstract final class ColoresTorta {
  static const azul = Color(0xFF2A78D6);
  static const naranja = Color(0xFFEB6834);
  static const verdeAgua = Color(0xFF1BAF7A);
  static const amarillo = Color(0xFFEDA100);
  static const sinDatos = Color(0xFFE2E8F0);
}

class PorcionTorta {
  const PorcionTorta({
    required this.etiqueta,
    required this.valor,
    required this.color,
  });

  final String etiqueta;
  final int valor;
  final Color color;
}

/// Tarjeta con un gráfico circular (torta entera) y una leyenda con cantidad
/// y porcentaje de cada porción.
class TarjetaGraficoTorta extends StatelessWidget {
  const TarjetaGraficoTorta({
    super.key,
    required this.titulo,
    required this.porciones,
    required this.textoSinDatos,
  });

  final String titulo;
  final List<PorcionTorta> porciones;
  final String textoSinDatos;

  int get _total => porciones.fold(0, (suma, p) => suma + p.valor);

  static String formatoPorcentaje(double valor) {
    final redondeado = (valor * 10).round() / 10;
    final texto = redondeado == redondeado.roundToDouble()
        ? redondeado.toStringAsFixed(0)
        : redondeado.toStringAsFixed(1).replaceAll('.', ',');
    return '$texto %';
  }

  @override
  Widget build(BuildContext context) {
    final total = _total;
    final resumen = total == 0
        ? '$titulo: $textoSinDatos'
        : '$titulo: ${[for (final p in porciones) '${p.etiqueta} ${formatoPorcentaje(porcentaje(p.valor, total))}'].join(', ')}';

    return Tarjeta(
      padding: const EdgeInsets.all(AppTheme.espacioMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo, style: AppTheme.tituloSeccion),
          const SizedBox(height: AppTheme.espacioMd),
          Center(
            child: Semantics(
              label: resumen,
              excludeSemantics: true,
              child: SizedBox.square(
                dimension: 168,
                child: CustomPaint(
                  painter: _PintorTorta(
                    valores: [for (final p in porciones) p.valor],
                    colores: [for (final p in porciones) p.color],
                    separador: AppTheme.paleta(context).superficie,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppTheme.espacioMd),
          if (total == 0)
            Text(textoSinDatos, style: AppTheme.textoAyudaCampo)
          else
            for (final p in porciones)
              Padding(
                padding: const EdgeInsets.only(top: AppTheme.espacioXs),
                child: _FilaLeyenda(
                  porcion: p,
                  porcentaje: porcentaje(p.valor, total),
                ),
              ),
          const SizedBox(height: AppTheme.espacioSm),
          Text(textosActuales.admTotalDato(total), style: AppTheme.etiquetaCampo),
        ],
      ),
    );
  }
}

class _FilaLeyenda extends StatelessWidget {
  const _FilaLeyenda({required this.porcion, required this.porcentaje});

  final PorcionTorta porcion;
  final double porcentaje;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: porcion.color,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      const SizedBox(width: AppTheme.espacioSm),
      Expanded(child: Text(porcion.etiqueta, style: AppTheme.textoAyudaCampo)),
      Text(
        '${porcion.valor} · '
        '${TarjetaGraficoTorta.formatoPorcentaje(porcentaje)}',
        style: AppTheme.etiquetaCampo,
      ),
    ],
  );
}

class _PintorTorta extends CustomPainter {
  _PintorTorta({
    required this.valores,
    required this.colores,
    required this.separador,
  });

  final List<int> valores;
  final List<Color> colores;
  final Color separador;

  /// Línea blanca entre porciones, en píxeles.
  static const _separacion = 2.0;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: size.shortestSide / 2,
    );
    final relleno = Paint()..style = PaintingStyle.fill;

    final total = valores.fold(0, (suma, v) => suma + v);
    if (total == 0) {
      canvas.drawOval(rect, relleno..color = ColoresTorta.sinDatos);
      return;
    }
    final separador = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _separacion
      ..strokeJoin = StrokeJoin.round
      ..color = this.separador;
    final conValor = valores.where((v) => v > 0).length;
    var inicio = -math.pi / 2;
    for (var i = 0; i < valores.length; i++) {
      if (valores[i] <= 0) continue;
      final barrido = valores[i] / total * 2 * math.pi;
      canvas.drawArc(rect, inicio, barrido, true, relleno..color = colores[i]);
      if (conValor > 1) {
        canvas.drawArc(rect, inicio, barrido, true, separador);
      }
      inicio += barrido;
    }
  }

  @override
  bool shouldRepaint(_PintorTorta anterior) =>
      anterior.separador != separador ||
      !_mismaLista(anterior.valores, valores) ||
      !_mismaLista(anterior.colores, colores);

  static bool _mismaLista<T>(List<T> a, List<T> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
