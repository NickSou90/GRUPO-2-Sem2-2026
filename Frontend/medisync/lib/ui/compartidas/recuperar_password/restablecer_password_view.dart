import 'package:flutter/material.dart';

import '../../../data/repositories/cuenta_repo.dart';
import '../../../l10n/idioma_app.dart';
import 'definir_password_view.dart';
import 'recuperar_password_view_model.dart';

String get textoPasswordRestablecida => textosActuales.restablecerExito;

/// RF-04 paso 2 — pantalla pública que abre el enlace del correo
/// (`FRONT_URL/restablecer-password?token=…`, ver `EnlacesFront` del
/// backend). Define la nueva contraseña con el [token] del enlace.
class RestablecerPasswordView extends StatelessWidget {
  const RestablecerPasswordView({
    super.key,
    required this.token,
    required this.repositorio,
    required this.onIrAlInicio,
  });

  final String? token;
  final CuentaRepo repositorio;

  /// Navega al inicio público (desde ahí se inicia sesión).
  final VoidCallback onIrAlInicio;

  @override
  Widget build(BuildContext context) {
    final textos = context.textos;
    return PantallaDefinirPassword(
      crearModelo: () =>
          RestablecerPasswordViewModel(repositorio: repositorio, token: token),
      textos: TextosDefinirPassword(
        titulo: textos.restablecerTitulo,
        subtitulo: textos.restablecerSubtitulo,
        textoExito: textoPasswordRestablecida,
        textoBoton: textos.restablecerTitulo,
        prefijoClaves: 'restablecer',
        claveBoton: 'boton-restablecer-password',
      ),
      onIrAlInicio: onIrAlInicio,
    );
  }
}
