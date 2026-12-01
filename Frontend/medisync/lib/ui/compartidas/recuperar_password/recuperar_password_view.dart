import 'package:flutter/material.dart';

import '../../../data/repositories/cuenta_repo.dart';
import '../../componentes/banner_mensaje.dart';
import '../../componentes/boton_principal.dart';
import '../../componentes/campo_clave.dart';
import '../../componentes/campo_formulario.dart';
import '../../estilos/app_theme.dart';
import '../iniciar_sesion/componentes/banner_error_sesion.dart';
import 'recuperar_password_view_model.dart';

/// Confirmación neutra del paso 1: el backend responde igual exista o no la
/// cuenta (RNF-09), así que la UI tampoco lo revela.
const textoEnlaceEnviado =
    'Si el correo corresponde a una cuenta registrada, te enviamos un enlace '
    'para restablecer la contraseña. Revisa tu bandeja de entrada y la '
    'carpeta de correo no deseado.';

/// RF-04 paso 1 — pop-up «¿Olvidó su contraseña?». Se abre encima del
/// pop-up de inicio de sesión; «Volver» lo cierra y deja el login a la vista.
Future<void> mostrarRecuperarPassword(
  BuildContext context, {
  required CuentaRepo repositorio,
  String correoInicial = '',
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog(
      insetPadding: const EdgeInsets.all(AppTheme.espacioMd),
      constraints: const BoxConstraints(maxWidth: AppTheme.anchoTarjetaModal),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
      ),
      backgroundColor: AppTheme.paleta(context).superficie,
      child: SingleChildScrollView(
        child: RecuperarPasswordView(
          repositorio: repositorio,
          correoInicial: correoInicial,
          onCerrar: () => Navigator.of(dialogContext).pop(),
        ),
      ),
    ),
  );
}

class RecuperarPasswordView extends StatefulWidget {
  const RecuperarPasswordView({
    super.key,
    required this.repositorio,
    required this.onCerrar,
    this.correoInicial = '',
  });

  final CuentaRepo repositorio;
  final VoidCallback onCerrar;
  final String correoInicial;

  @override
  State<RecuperarPasswordView> createState() => _RecuperarPasswordViewState();
}

class _RecuperarPasswordViewState extends State<RecuperarPasswordView> {
  late final _modelo = SolicitarRecuperacionViewModel(
    repositorio: widget.repositorio,
  );
  late final _correo = TextEditingController(text: widget.correoInicial.trim());

  @override
  void dispose() {
    _modelo.dispose();
    _correo.dispose();
    super.dispose();
  }

  void _enviar() => _modelo.enviar(_correo.text);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => Padding(
        padding: EdgeInsets.all(
          constraints.maxWidth < 420 ? AppTheme.espacioMd : AppTheme.espacioXl,
        ),
        child: ListenableBuilder(
          listenable: _modelo,
          builder: (context, _) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Recuperar contraseña',
                textAlign: TextAlign.center,
                style: AppTheme.tituloTarjetaModal,
              ),
              const SizedBox(height: AppTheme.espacioSm),
              const Text(
                'Ingresa el correo de tu cuenta y te enviaremos un enlace '
                'para definir una nueva contraseña.',
                textAlign: TextAlign.center,
                style: AppTheme.subtituloTarjetaModal,
              ),
              const SizedBox(height: AppTheme.espacioLg),
              if (_modelo.exito) ...[
                const BannerMensaje(
                  tipo: TipoBanner.exito,
                  texto: textoEnlaceEnviado,
                ),
                const SizedBox(height: AppTheme.espacioLg),
                BotonPrincipal(
                  key: const Key('boton-volver-login'),
                  texto: 'Volver a iniciar sesión',
                  onPressed: widget.onCerrar,
                ),
              ] else ...[
                if (_modelo.banner != null) ...[
                  BannerErrorSesion(mensaje: _modelo.banner!),
                  const SizedBox(height: AppTheme.espacioMd),
                ],
                CampoFormulario(
                  key: const Key('campo-correo-recuperacion'),
                  etiqueta: 'Correo electrónico',
                  icono: Icons.email_outlined,
                  controller: _correo,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.email],
                  habilitado: !_modelo.enviando,
                  onChanged: (_) => _modelo.descartarBanner(),
                  onFieldSubmitted: (_) => _enviar(),
                ),
                const SizedBox(height: AppTheme.espacioLg),
                AccionesFormulario(
                  secundaria: BotonSecundario(
                    texto: 'Volver',
                    onPressed: _modelo.enviando ? null : widget.onCerrar,
                  ),
                  principal: BotonPrincipal(
                    key: const Key('boton-enviar-recuperacion'),
                    texto: 'Enviar enlace',
                    icono: Icons.send_outlined,
                    cargando: _modelo.enviando,
                    onPressed: _enviar,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
