import 'package:flutter/material.dart';

import '../../estilos/app_theme.dart';
import '../../../l10n/idioma_app.dart';

/// Botón de idioma de la barra pública (y del login, que se abre encima),
/// al lado del de modo oscuro. Abre un menú con las mismas opciones que
/// «Preferencias»: automático, español o inglés.
class SelectorIdiomaInicio extends StatelessWidget {
  const SelectorIdiomaInicio({super.key});

  static const clave = ValueKey('selector-idioma-inicio');

  @override
  Widget build(BuildContext context) {
    final idioma = IdiomaScope.maybeOf(context);
    final paleta = AppTheme.paleta(context);
    final textos = context.textos;
    final actual = idioma?.preferencia ?? PreferenciaIdioma.automatico;
    return PopupMenuButton<PreferenciaIdioma>(
      key: clave,
      tooltip: textos.preferenciasIdioma,
      enabled: idioma != null,
      icon: Icon(Icons.translate, color: paleta.primario),
      onSelected: (nueva) => cambiarConAviso(context, idioma!, nueva),
      itemBuilder: (context) => [
        for (final opcion in PreferenciaIdioma.values)
          CheckedPopupMenuItem<PreferenciaIdioma>(
            value: opcion,
            checked: opcion == actual,
            child: Text(opcion.nombrePropio ?? textos.idiomaAutomatico),
          ),
      ],
    );
  }

  /// Cambia el idioma y, si no se pudo guardar, lo avisa con un mensaje.
  static Future<void> cambiarConAviso(
    BuildContext context,
    IdiomaController idioma,
    PreferenciaIdioma nueva,
  ) async {
    try {
      await idioma.cambiar(nueva);
    } on Exception {
      if (!context.mounted) return;
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(context.textos.idiomaNoGuardado)),
        );
    }
  }
}
