import 'package:flutter/material.dart';

import '../../../data/repositories/cuenta_repo.dart';
import '../../componentes/boton_principal.dart';
import '../../componentes/campo_clave.dart';
import '../../estilos/app_theme.dart';
import '../iniciar_sesion/componentes/banner_error_sesion.dart';
import 'cambiar_password_view_model.dart';

/// Mensaje que muestra «Seguridad» tras un cambio exitoso.
const textoPasswordActualizada = 'La contraseña se actualizó correctamente.';

/// RF-03 — formulario de cambio de contraseña (contraseña actual, nueva y
/// confirmación), integrado en la tarjeta «Contraseña» de «Seguridad». Tras
/// un cambio exitoso limpia los campos y avisa con [onCambiada].
class CambiarPasswordView extends StatefulWidget {
  const CambiarPasswordView({
    super.key,
    required this.repositorio,
    this.onCambiada,
    this.movil = false,
  });

  static const claveConfirmar = Key('boton-confirmar-cambio-password');

  final CuentaRepo repositorio;

  /// Se invoca cuando la contraseña se cambió (el llamador muestra la
  /// confirmación).
  final VoidCallback? onCambiada;

  /// En móvil los campos y el botón ocupan todo el ancho.
  final bool movil;

  @override
  State<CambiarPasswordView> createState() => _CambiarPasswordViewState();
}

class _CambiarPasswordViewState extends State<CambiarPasswordView> {
  late final CambiarPasswordViewModel _modelo = CambiarPasswordViewModel(
    repositorio: widget.repositorio,
  )..addListener(_alCambiarModelo);

  final _actual = TextEditingController();
  final _nueva = TextEditingController();
  final _confirmacion = TextEditingController();

  void _alCambiarModelo() {
    if (!_modelo.exito) return;
    for (final campo in [_actual, _nueva, _confirmacion]) {
      campo.clear();
    }
    FocusScope.of(context).unfocus();
    _modelo.reiniciar();
    widget.onCambiada?.call();
  }

  @override
  void dispose() {
    _modelo
      ..removeListener(_alCambiarModelo)
      ..dispose();
    _actual.dispose();
    _nueva.dispose();
    _confirmacion.dispose();
    super.dispose();
  }

  void _enviar() {
    if (_modelo.enviando) return;
    _modelo.cambiar(
      actual: _actual.text,
      nueva: _nueva.text,
      confirmacion: _confirmacion.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final formulario = ListenableBuilder(
      listenable: _modelo,
      builder: (context, _) => AutofillGroup(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_modelo.banner != null) ...[
              BannerErrorSesion(mensaje: _modelo.banner!),
              const SizedBox(height: AppTheme.espacioMd),
            ],
            CampoClave(
              key: const Key('campo-password-actual'),
              etiqueta: 'Contraseña actual',
              placeholder: 'Ingrese su contraseña actual',
              controller: _actual,
              habilitado: !_modelo.enviando,
              autofillHints: const [AutofillHints.password],
              onChanged: (_) => _modelo.descartarBanner(),
            ),
            const SizedBox(height: AppTheme.espacioMd),
            CampoClave(
              key: const Key('campo-password-nueva'),
              etiqueta: 'Nueva contraseña',
              placeholder: 'Ingrese la nueva contraseña',
              ayuda:
                  'Mínimo ${CambiarPasswordViewModel.largoMinimo} '
                  'caracteres, distinta de la actual.',
              controller: _nueva,
              habilitado: !_modelo.enviando,
              autofillHints: const [AutofillHints.newPassword],
              onChanged: (_) => _modelo.descartarBanner(),
            ),
            const SizedBox(height: AppTheme.espacioMd),
            CampoClave(
              key: const Key('campo-password-confirmacion'),
              etiqueta: 'Confirmar nueva contraseña',
              placeholder: 'Repita la nueva contraseña',
              controller: _confirmacion,
              habilitado: !_modelo.enviando,
              autofillHints: const [AutofillHints.newPassword],
              onChanged: (_) => _modelo.descartarBanner(),
              onSubmitted: (_) => _enviar(),
            ),
            const SizedBox(height: AppTheme.espacioLg),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: SizedBox(
                width: widget.movil ? double.infinity : null,
                child: BotonPrincipal(
                  key: CambiarPasswordView.claveConfirmar,
                  texto: 'Cambiar contraseña',
                  icono: Icons.check,
                  cargando: _modelo.enviando,
                  onPressed: _enviar,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (widget.movil) return formulario;
    // En web los campos no se estiran a todo el ancho de la tarjeta.
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: AppTheme.anchoFormularioPassword,
        ),
        child: formulario,
      ),
    );
  }
}
