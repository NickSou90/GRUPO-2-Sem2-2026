import 'package:flutter/material.dart';

import '../../../data/repositories/cuenta_repo.dart';
import 'definir_password_view.dart';
import 'recuperar_password_view_model.dart';

const textoPasswordRestablecida =
    'Su contraseña se restableció correctamente. Ya puede iniciar sesión con '
    'la nueva contraseña.';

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
  Widget build(BuildContext context) => PantallaDefinirPassword(
    crearModelo: () =>
        RestablecerPasswordViewModel(repositorio: repositorio, token: token),
    textos: const TextosDefinirPassword(
      titulo: 'Restablecer contraseña',
      subtitulo:
          'Defina la nueva contraseña de su cuenta. Por seguridad, se '
          'cerrarán todas las sesiones abiertas.',
      textoExito: textoPasswordRestablecida,
      textoBoton: 'Restablecer contraseña',
      prefijoClaves: 'restablecer',
      claveBoton: 'boton-restablecer-password',
    ),
    onIrAlInicio: onIrAlInicio,
  );
}
