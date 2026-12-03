import 'package:flutter/material.dart';

import '../../../data/repositories/cuenta_repo.dart';
import '../../componentes/boton_principal.dart';
import '../../componentes/campo_clave.dart';
import '../../estilos/app_theme.dart';
import '../iniciar_sesion/componentes/banner_error_sesion.dart';
import 'cambiar_password_view_model.dart';
import '../../../l10n/idioma_app.dart';

/// Mensaje que muestra «Seguridad» tras un cambio exitoso.
String get textoPasswordActualizada => textosActuales.claveActualizada;

/// RF-03 — cambio de contraseña integrado en la tarjeta «Contraseña» de
/// «Seguridad». Empieza con un botón «Cambiar contraseña» que despliega ahí
/// mismo los campos (actual, nueva y confirmación) con «Cancelar» y
/// «Guardar». Tras un cambio exitoso se vuelve a plegar y avisa con
/// [onCambiada].
class CambiarPasswordView extends StatefulWidget {
  const CambiarPasswordView({
    super.key,
    required this.repositorio,
    this.onCambiada,
    this.movil = false,
  });

  static const claveAbrir = Key('boton-cambiar-password');
  static const claveConfirmar = Key('boton-confirmar-cambio-password');
  static const claveCancelar = Key('boton-cancelar-cambio-password');

  final CuentaRepo repositorio;

  /// Se invoca cuando la contraseña se cambió (el llamador muestra la
  /// confirmación).
  final VoidCallback? onCambiada;

  /// En móvil los campos y los botones ocupan todo el ancho.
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

  /// Si los campos están desplegados.
  bool _abierto = false;

  void _alCambiarModelo() {
    if (!_modelo.exito) return;
    _cerrar();
    widget.onCambiada?.call();
  }

  void _abrir() => setState(() => _abierto = true);

  /// Pliega el formulario y descarta lo escrito y el mensaje de error.
  void _cerrar() {
    for (final campo in [_actual, _nueva, _confirmacion]) {
      campo.clear();
    }
    FocusScope.of(context).unfocus();
    _modelo.reiniciar();
    setState(() => _abierto = false);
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
    final contenido = AnimatedSize(
      duration: const Duration(milliseconds: 200),
      alignment: AlignmentDirectional.topStart,
      child: _abierto ? _formulario() : _botonAbrir(),
    );
    if (widget.movil) return contenido;
    // En web los campos no se estiran a todo el ancho de la tarjeta.
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: AppTheme.anchoFormularioPassword,
        ),
        child: contenido,
      ),
    );
  }

  Widget _botonAbrir() => Align(
    alignment: AlignmentDirectional.centerStart,
    child: SizedBox(
      width: widget.movil ? double.infinity : null,
      child: BotonSecundario(
        key: CambiarPasswordView.claveAbrir,
        texto: context.textos.claveCambiar,
        icono: Icons.lock_reset,
        onPressed: _abrir,
      ),
    ),
  );

  Widget _formulario() => ListenableBuilder(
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
            etiqueta: context.textos.claveActualEtiqueta,
            placeholder: context.textos.claveActualPlaceholder,
            controller: _actual,
            habilitado: !_modelo.enviando,
            autofillHints: const [AutofillHints.password],
            onChanged: (_) => _modelo.descartarBanner(),
          ),
          const SizedBox(height: AppTheme.espacioMd),
          CampoClave(
            key: const Key('campo-password-nueva'),
            etiqueta: context.textos.claveNuevaEtiqueta,
            placeholder: context.textos.claveNuevaPlaceholder,
            ayuda: context.textos.claveAyudaMinimoDistinta(
              CambiarPasswordViewModel.largoMinimo,
            ),
            controller: _nueva,
            habilitado: !_modelo.enviando,
            autofillHints: const [AutofillHints.newPassword],
            onChanged: (_) => _modelo.descartarBanner(),
          ),
          const SizedBox(height: AppTheme.espacioMd),
          CampoClave(
            key: const Key('campo-password-confirmacion'),
            etiqueta: context.textos.claveNuevaConfirmarEtiqueta,
            placeholder: context.textos.claveNuevaConfirmarPlaceholder,
            controller: _confirmacion,
            habilitado: !_modelo.enviando,
            autofillHints: const [AutofillHints.newPassword],
            onChanged: (_) => _modelo.descartarBanner(),
            onSubmitted: (_) => _enviar(),
          ),
          const SizedBox(height: AppTheme.espacioLg),
          AccionesFormulario(
            secundaria: BotonSecundario(
              key: CambiarPasswordView.claveCancelar,
              texto: context.textos.comunCancelar,
              onPressed: _modelo.enviando ? null : _cerrar,
            ),
            principal: BotonPrincipal(
              key: CambiarPasswordView.claveConfirmar,
              texto: context.textos.comunGuardar,
              icono: Icons.check,
              cargando: _modelo.enviando,
              onPressed: _enviar,
            ),
          ),
        ],
      ),
    ),
  );
}
