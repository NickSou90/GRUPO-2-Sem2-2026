import 'package:flutter/material.dart';

/// Amplía [child] de forma uniforme cuando el espacio disponible es más
/// ancho que [anchoDiseno], para que la pantalla conserve sus proporciones
/// (tipografía, tarjetas y márgenes) en cualquier resolución.
///
/// Hasta [anchoDiseno] no hace nada: el contenido se adapta como siempre.
/// Por encima, [child] se arma con el ancho de diseño (y el alto
/// proporcional) y se dibuja ampliado hasta llenar el espacio, con un tope
/// de [escalaMaxima]. El `MediaQuery` de [child] informa ese tamaño de
/// diseño, así los `Scaffold`, `SafeArea` y `LayoutBuilder` internos
/// trabajan en sus unidades.
class EscalaProporcional extends StatelessWidget {
  const EscalaProporcional({
    super.key,
    required this.anchoDiseno,
    required this.child,
    this.escalaMaxima = double.infinity,
  });

  final double anchoDiseno;
  final double escalaMaxima;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.hasBoundedWidth || !constraints.hasBoundedHeight) {
          return child;
        }
        final escala = (constraints.maxWidth / anchoDiseno).clamp(
          1.0,
          escalaMaxima,
        );
        if (escala == 1.0) return child;

        final medidas = MediaQuery.of(context);
        final tamano = Size(
          constraints.maxWidth / escala,
          constraints.maxHeight / escala,
        );
        return ClipRect(
          child: FittedBox(
            fit: BoxFit.contain,
            alignment: Alignment.topLeft,
            child: SizedBox.fromSize(
              size: tamano,
              child: MediaQuery(
                data: medidas.copyWith(
                  size: tamano,
                  padding: medidas.padding / escala,
                  viewPadding: medidas.viewPadding / escala,
                  viewInsets: medidas.viewInsets / escala,
                ),
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}
