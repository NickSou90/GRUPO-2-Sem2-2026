import 'package:flutter/material.dart';

import '../../estilos/app_theme.dart';
import '../barra_navegacion.dart';
import '../escala_proporcional.dart';

/// Amplía todo el panel un [AppTheme.escalaAdmin] (barra, fondo y
/// contenido), salvo cuando el espacio útil quedaría por debajo de
/// [AppTheme.anchoMovil].
class EscalaPanel extends StatelessWidget {
  const EscalaPanel({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final ancho = constraints.maxWidth;
        final amplia = ancho / AppTheme.escalaAdmin >= AppTheme.anchoMovil;
        return EscalaProporcional(
          anchoDiseno: amplia ? ancho / AppTheme.escalaAdmin : ancho,
          escalaMaxima: AppTheme.escalaAdmin,
          child: child,
        );
      },
    );
  }
}

/// Fondo de los paneles por rol: grilla de puntos tenue y el símbolo
/// de MediSync como marca de agua abajo a la derecha.
class FondoPanel extends StatelessWidget {
  const FondoPanel({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ExcludeSemantics(
          child: CustomPaint(painter: _PuntosFondoPanel()),
        ),
        Positioned(
          right: -AppTheme.ladoMarcaAguaAdmin * 0.18,
          bottom: -AppTheme.ladoMarcaAguaAdmin * 0.12,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: Opacity(
                opacity: AppTheme.opacidadMarcaAguaAdmin,
                // Solo el símbolo: se recorta el texto «mediSync» del logo.
                child: ClipRect(
                  child: Align(
                    alignment: Alignment.topCenter,
                    heightFactor: 0.62,
                    child: Image.asset(
                      BarraNavegacion.rutaLogo,
                      width: AppTheme.ladoMarcaAguaAdmin,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _PuntosFondoPanel extends CustomPainter {
  const _PuntosFondoPanel();

  @override
  void paint(Canvas canvas, Size size) {
    final pintura = Paint()..color = AppTheme.puntoFondoAdmin;
    const paso = AppTheme.separacionPuntosFondoAdmin;
    for (var y = paso / 2; y < size.height; y += paso) {
      for (var x = paso / 2; x < size.width; x += paso) {
        canvas.drawCircle(Offset(x, y), AppTheme.radioPuntoFondoAdmin, pintura);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PuntosFondoPanel oldDelegate) => false;
}
