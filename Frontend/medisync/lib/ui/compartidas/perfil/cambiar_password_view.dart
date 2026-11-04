import 'package:flutter/material.dart';

import '../../../data/repositories/cuenta_repo.dart';
import '../../componentes/boton_principal.dart';
import '../../componentes/campo_clave.dart';
import '../../estilos/app_theme.dart';
import '../iniciar_sesion/componentes/banner_error_sesion.dart';
import 'cambiar_password_view_model.dart';

/// Mensaje que muestra el perfil tras un cambio exitoso.
const textoPasswordActualizada = 'La contraseña se actualizó correctamente.';

/// RF-03 — abre el cambio de contraseña como pop-up. Devuelve `true` si la
/// contraseña se cambió (el llamador muestra la confirmación).
Future<bool> mostrarCambiarPassword(
  BuildContext context, {
  required CuentaRepo repositorio,
}) async {
  final cambiada = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => Dialog(
      insetPadding: const EdgeInsets.all(AppTheme.espacioMd),
      constraints: const BoxConstraints(maxWidth: AppTheme.anchoTarjetaModal),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
      ),
      backgroundColor: AppTheme.superficie,
      child: SingleChildScrollView(
        child: CambiarPasswordView(
          repositorio: repositorio,
          onCerrar: (exito) => Navigator.of(dialogContext).pop(exito),
        ),
      ),
    ),
  );
  return cambiada ?? false;
}

/// RF-03 — formulario de cambio de contraseña (contraseña actual, nueva y
/// confirmación). Sin `Scaffold`: se monta dentro del `Dialog` de
/// [mostrarCambiarPassword].
class CambiarPasswordView extends StatefulWidget {
  const CambiarPasswordView({
    super.key,
    required this.repositorio,
    required this.onCerrar,
  });

  final CuentaRepo repositorio;

  /// Se invoca con `true` tras el éxito y con `false` al cancelar.
  final ValueChanged<bool> onCerrar;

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
    if (_modelo.exito) widget.onCerrar(true);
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
    return LayoutBuilder(
      builder: (context, constraints) {
        final relleno = constraints.maxWidth < 420
            ? AppTheme.espacioMd
            : AppTheme.espacioXl;
        return Padding(
          padding: EdgeInsets.all(relleno),
          child: ListenableBuilder(
            listenable: _modelo,
            builder: (context, _) => AutofillGroup(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Cambiar contraseña',
                    textAlign: TextAlign.center,
                    style: AppTheme.tituloTarjetaModal,
                  ),
                  const SizedBox(height: AppTheme.espacioSm),
                  const Text(
                    'Ingrese su contraseña actual y la nueva contraseña. '
                    'Las demás sesiones abiertas de su cuenta se cerrarán.',
                    textAlign: TextAlign.center,
                    style: AppTheme.subtituloTarjetaModal,
                  ),
                  const SizedBox(height: AppTheme.espacioLg),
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
                  AccionesFormulario(
                    secundaria: BotonSecundario(
                      texto: 'Cancelar',
                      onPressed: _modelo.enviando
                          ? null
                          : () => widget.onCerrar(false),
                    ),
                    principal: BotonPrincipal(
                      key: const Key('boton-confirmar-cambio-password'),
                      texto: 'Cambiar contraseña',
                      icono: Icons.check,
                      cargando: _modelo.enviando,
                      onPressed: _enviar,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
