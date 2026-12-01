import 'package:flutter/material.dart';

/// Diálogo que pide confirmar «Cerrar sesión» antes de cerrarla, desde el
/// menú de la cuenta (web y móvil).
abstract final class ConfirmarCierreSesion {
  static const titulo = 'Cerrar sesión';
  static const mensaje = '¿Quieres cerrar la sesión?';
  static const textoCancelar = 'Cancelar';
  static const textoConfirmar = 'Cerrar sesión';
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
        title: const Text(titulo),
        content: const Text(mensaje),
        actions: [
          TextButton(
            key: claveCancelar,
            onPressed: () => Navigator.pop(dialogo, false),
            child: const Text(textoCancelar),
          ),
          FilledButton(
            key: claveConfirmar,
            onPressed: () => Navigator.pop(dialogo, true),
            child: const Text(textoConfirmar),
          ),
        ],
      ),
    );
    if (confirmado == true) onCerrarSesion();
  }
}
