import 'package:flutter/material.dart';
import '../../l10n/idioma_app.dart';

/// Diálogo que pide confirmar «Cerrar sesión» antes de cerrarla, desde el
/// menú de la cuenta (web y móvil).
abstract final class ConfirmarCierreSesion {
  static String get titulo => textosActuales.comunCerrarSesion;
  static String get mensaje => textosActuales.cuentaConfirmarCierre;
  static String get textoCancelar => textosActuales.comunCancelar;
  static String get textoConfirmar => textosActuales.comunCerrarSesion;
  static const claveConfirmar = Key('confirmar-cerrar-sesion');
  static const claveCancelar = Key('cancelar-cerrar-sesion');

  /// Muestra el diálogo y, si el usuario confirma, llama a [onCerrarSesion].
  static Future<void> preguntar(
    BuildContext context,
    VoidCallback? onCerrarSesion,
  ) async {
    if (onCerrarSesion == null) return;
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        title: Text(titulo),
        content: Text(mensaje),
        actions: [
          TextButton(
            key: claveCancelar,
            onPressed: () => Navigator.pop(dialogo, false),
            child: Text(textoCancelar),
          ),
          FilledButton(
            key: claveConfirmar,
            onPressed: () => Navigator.pop(dialogo, true),
            child: Text(textoConfirmar),
          ),
        ],
      ),
    );
    if (confirmado == true) onCerrarSesion();
  }
}
