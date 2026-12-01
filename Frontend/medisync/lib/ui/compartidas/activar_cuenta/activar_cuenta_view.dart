import 'package:flutter/material.dart';

import '../../../data/repositories/cuenta_repo.dart';
import '../recuperar_password/definir_password_view.dart';
import '../recuperar_password/recuperar_password_view_model.dart';

const textoCuentaActivada =
    'Tu cuenta quedó activada. Ya puedes iniciar sesión con tu correo y la '
    'contraseña que definiste.';

/// RF-27 (CU 3.3, cierre) — pantalla pública que abre el enlace del correo
/// de activación (`FRONT_URL/activar-cuenta?token=…`, ver `EnlacesFront` del
/// backend). El usuario interno recién dado de alta define su primera
/// contraseña con el [token] del enlace; el enlace dura 1 hora y es de un
/// solo uso (el administrador puede reenviarlo desde el backend).
class ActivarCuentaView extends StatelessWidget {
  const ActivarCuentaView({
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
        ActivarCuentaViewModel(repositorio: repositorio, token: token),
    textos: const TextosDefinirPassword(
      titulo: 'Activar cuenta',
      subtitulo:
          'Te dieron de alta en MediSync. Define la contraseña con la que '
          'vas a iniciar sesión.',
      textoExito: textoCuentaActivada,
      textoBoton: 'Activar cuenta',
      etiquetaCampo: 'Contraseña',
      placeholderCampo: 'Ingresa tu contraseña',
      etiquetaConfirmacion: 'Confirmar contraseña',
      placeholderConfirmacion: 'Repite la contraseña',
      prefijoClaves: 'activar',
      claveBoton: 'boton-activar-cuenta',
    ),
    onIrAlInicio: onIrAlInicio,
  );
}
