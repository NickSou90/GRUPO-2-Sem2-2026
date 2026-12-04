import 'package:flutter/material.dart';

import '../../../data/repositories/cuenta_repo.dart';
import '../../../l10n/idioma_app.dart';
import '../recuperar_password/definir_password_view.dart';
import '../recuperar_password/recuperar_password_view_model.dart';

String get textoCuentaActivada => textosActuales.activarExito;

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
  Widget build(BuildContext context) {
    final textos = context.textos;
    return PantallaDefinirPassword(
      crearModelo: () =>
          ActivarCuentaViewModel(repositorio: repositorio, token: token),
      textos: TextosDefinirPassword(
        titulo: textos.activarTitulo,
        subtitulo: textos.activarSubtitulo,
        textoExito: textoCuentaActivada,
        textoBoton: textos.activarTitulo,
        etiquetaCampo: textos.comunContrasena,
        placeholderCampo: textos.activarPlaceholderClave,
        etiquetaConfirmacion: textos.activarConfirmarEtiqueta,
        placeholderConfirmacion: textos.activarConfirmarPlaceholder,
        prefijoClaves: 'activar',
        claveBoton: 'boton-activar-cuenta',
      ),
      onIrAlInicio: onIrAlInicio,
    );
  }
}
