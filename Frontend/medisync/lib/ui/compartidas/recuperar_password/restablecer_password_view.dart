import 'package:flutter/material.dart';

import '../../../data/repositories/cuenta_repo.dart';
import '../../componentes/banner_mensaje.dart';
import '../../componentes/boton_principal.dart';
import '../../componentes/campo_clave.dart';
import '../../estilos/app_theme.dart';
import '../iniciar_sesion/componentes/banner_error_sesion.dart';
import '../perfil/cambiar_password_view_model.dart';
import 'recuperar_password_view_model.dart';

const textoPasswordRestablecida =
    'Su contraseña se restableció correctamente. Ya puede iniciar sesión con '
    'la nueva contraseña.';

/// RF-04 paso 2 — pantalla pública que abre el enlace del correo
/// (`FRONT_URL/restablecer-password?token=…`, ver `EnlacesFront` del
/// backend). Define la nueva contraseña con el [token] del enlace.
class RestablecerPasswordView extends StatefulWidget {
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
  State<RestablecerPasswordView> createState() =>
      _RestablecerPasswordViewState();
}

class _RestablecerPasswordViewState extends State<RestablecerPasswordView> {
  late final _modelo = RestablecerPasswordViewModel(
    repositorio: widget.repositorio,
    token: widget.token,
  );
  final _nueva = TextEditingController();
  final _confirmacion = TextEditingController();

  @override
  void dispose() {
    _modelo.dispose();
    _nueva.dispose();
    _confirmacion.dispose();
    super.dispose();
  }

  void _enviar() => _modelo.restablecer(
    nueva: _nueva.text,
    confirmacion: _confirmacion.text,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.fondo,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppTheme.espacioMd),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppTheme.anchoTarjetaModal,
              ),
              child: LayoutBuilder(
                builder: (context, constraints) => DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppTheme.superficie,
                    borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
                    boxShadow: AppTheme.sombraTarjeta,
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(
                      constraints.maxWidth < 420
                          ? AppTheme.espacioMd
                          : AppTheme.espacioXl,
                    ),
                    child: ListenableBuilder(
                      listenable: _modelo,
                      builder: (context, _) => _contenido(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _contenido() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Restablecer contraseña',
          textAlign: TextAlign.center,
          style: AppTheme.tituloTarjetaModal,
        ),
        const SizedBox(height: AppTheme.espacioSm),
        const Text(
          'Defina la nueva contraseña de su cuenta. Por seguridad, se '
          'cerrarán todas las sesiones abiertas.',
          textAlign: TextAlign.center,
          style: AppTheme.subtituloTarjetaModal,
        ),
        const SizedBox(height: AppTheme.espacioLg),
        if (_modelo.exito) ...[
          const BannerMensaje(
            tipo: TipoBanner.exito,
            texto: textoPasswordRestablecida,
          ),
          const SizedBox(height: AppTheme.espacioLg),
          BotonPrincipal(
            key: const Key('boton-ir-al-inicio'),
            texto: 'Ir al inicio',
            onPressed: widget.onIrAlInicio,
          ),
        ] else if (!_modelo.enlaceValido) ...[
          const BannerErrorSesion(
            mensaje: RestablecerPasswordViewModel.errorEnlace,
          ),
          const SizedBox(height: AppTheme.espacioLg),
          BotonPrincipal(
            key: const Key('boton-ir-al-inicio'),
            texto: 'Ir al inicio',
            onPressed: widget.onIrAlInicio,
          ),
        ] else ...[
          if (_modelo.banner != null) ...[
            BannerErrorSesion(mensaje: _modelo.banner!),
            const SizedBox(height: AppTheme.espacioMd),
          ],
          AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CampoClave(
                  key: const Key('campo-restablecer-nueva'),
                  etiqueta: 'Nueva contraseña',
                  placeholder: 'Ingrese la nueva contraseña',
                  ayuda:
                      'Mínimo ${CambiarPasswordViewModel.largoMinimo} '
                      'caracteres.',
                  controller: _nueva,
                  habilitado: !_modelo.enviando,
                  autofillHints: const [AutofillHints.newPassword],
                  onChanged: (_) => _modelo.descartarBanner(),
                ),
                const SizedBox(height: AppTheme.espacioMd),
                CampoClave(
                  key: const Key('campo-restablecer-confirmacion'),
                  etiqueta: 'Confirmar nueva contraseña',
                  placeholder: 'Repita la nueva contraseña',
                  controller: _confirmacion,
                  habilitado: !_modelo.enviando,
                  autofillHints: const [AutofillHints.newPassword],
                  onChanged: (_) => _modelo.descartarBanner(),
                  onSubmitted: (_) => _enviar(),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTheme.espacioLg),
          AccionesFormulario(
            secundaria: BotonSecundario(
              texto: 'Cancelar',
              onPressed: _modelo.enviando ? null : widget.onIrAlInicio,
            ),
            principal: BotonPrincipal(
              key: const Key('boton-restablecer-password'),
              texto: 'Restablecer contraseña',
              icono: Icons.check,
              cargando: _modelo.enviando,
              onPressed: _enviar,
            ),
          ),
        ],
      ],
    );
  }
}
