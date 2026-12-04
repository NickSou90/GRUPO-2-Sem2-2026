import 'package:flutter/material.dart';

import '../estilos/app_theme.dart';

class EtiquetaCampoRequerida extends StatelessWidget {
  const EtiquetaCampoRequerida({super.key, required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    final paleta = AppTheme.paleta(context);
    return Text.rich(
      TextSpan(
        text: '$texto ',
        style: AppTheme.etiquetaCampo.copyWith(color: paleta.texto),
        children: [
          TextSpan(
            text: '*',
            style: TextStyle(
              color: AppTheme.colorConPaleta(context, AppTheme.peligro),
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
