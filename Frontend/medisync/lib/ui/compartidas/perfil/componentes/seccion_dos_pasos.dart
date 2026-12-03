import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/repositories/dos_pasos_repo.dart';
import '../../../componentes/banner_mensaje.dart';
import '../../../componentes/campo_clave.dart';
import '../../../estilos/app_theme.dart';
import '../../iniciar_sesion/componentes/banner_error_sesion.dart';
import '../dos_pasos_view_model.dart';
import '../../../../l10n/idioma_app.dart';

/// Verificación en dos pasos de la pantalla «Seguridad» (web y móvil):
/// interruptor del código por correo. Activarla abre un diálogo que pide
/// la contraseña y después el código enviado al correo; desactivarla pide
/// solo la contraseña.
class SeccionDosPasos extends StatefulWidget {
  const SeccionDosPasos({
    super.key,
    required this.repositorio,
    this.estiloTitulo = AppTheme.tituloSeccion,
  });

  final DosPasosRepo repositorio;

  /// La vista móvil usa su propio estilo de título de sección.
  final TextStyle estiloTitulo;

  @override
  State<SeccionDosPasos> createState() => _SeccionDosPasosState();
}

class _SeccionDosPasosState extends State<SeccionDosPasos> {
  late final DosPasosViewModel _modelo = DosPasosViewModel(
    repositorio: widget.repositorio,
  );

  @override
  void initState() {
    super.initState();
    _modelo.cargar();
  }

  @override
  void dispose() {
    _modelo.dispose();
    super.dispose();
  }

  void _alCambiar(bool activar) {
    _modelo.prepararDialogo();
    showDialog<void>(
      context: context,
      builder: (_) => activar
          ? _DialogoActivar(modelo: _modelo)
          : _DialogoDesactivar(modelo: _modelo),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _modelo,
      builder: (context, _) {
        final activa = _modelo.activa;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.textos.comunVerificacionDosPasos,
              style: widget.estiloTitulo,
            ),
            const SizedBox(height: AppTheme.espacioSm),
            Container(
              padding: const EdgeInsets.all(AppTheme.espacioMd),
              decoration: BoxDecoration(
                color: AppTheme.paleta(context).fondoCaja,
                border: Border.all(color: AppTheme.paleta(context).borde),
                borderRadius: BorderRadius.circular(AppTheme.radio),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.textos.dosPasosEtiqueta,
                          style: AppTheme.etiquetaCampo,
                        ),
                        const SizedBox(height: AppTheme.espacioXs),
                        Text(
                          context.textos.dosPasosAyuda,
                          style: AppTheme.textoAyudaCampo,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppTheme.espacioSm),
                  if (_modelo.cargando)
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.4),
                    )
                  else
                    Switch(
                      key: const Key('interruptor-dos-pasos'),
                      value: activa ?? false,
                      onChanged: activa == null ? null : _alCambiar,
                    ),
                ],
              ),
            ),
            if (_modelo.errorCarga case final error?) ...[
              const SizedBox(height: AppTheme.espacioSm),
              BannerErrorSesion(mensaje: error),
            ],
            if (_modelo.exito case final exito?) ...[
              const SizedBox(height: AppTheme.espacioSm),
              BannerMensaje(tipo: TipoBanner.exito, texto: exito),
            ],
          ],
        );
      },
    );
  }
}

/// Activación en dos pasos dentro del mismo diálogo: contraseña → código.
class _DialogoActivar extends StatefulWidget {
  const _DialogoActivar({required this.modelo});

  final DosPasosViewModel modelo;

  @override
  State<_DialogoActivar> createState() => _DialogoActivarState();
}

class _DialogoActivarState extends State<_DialogoActivar> {
  final _clave = TextEditingController();
  final _codigo = TextEditingController();

  @override
  void dispose() {
    _clave.dispose();
    _codigo.dispose();
    super.dispose();
  }

  Future<void> _enviarCodigo() async {
    final enviado = await widget.modelo.solicitarActivacion(_clave.text);
    if (enviado) _clave.clear();
  }

  Future<void> _activar() async {
    final activada = await widget.modelo.activar(_codigo.text);
    if (activada && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.modelo,
      builder: (context, _) {
        final modelo = widget.modelo;
        final correo = modelo.correoDelCodigo;
        final pideCodigo = correo != null;
        return AlertDialog(
          title: Text(context.textos.dosPasosActivarTitulo),
          content: SizedBox(
            width: AppTheme.anchoFormulario,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  pideCodigo
                      ? context.textos.loginExplicacionCodigo(correo)
                      : context.textos.dosPasosActivarExplicacion,
                  style: AppTheme.textoAyudaCampo,
                ),
                if (modelo.error case final error?) ...[
                  const SizedBox(height: AppTheme.espacioMd),
                  BannerErrorSesion(mensaje: error),
                ],
                const SizedBox(height: AppTheme.espacioMd),
                if (pideCodigo)
                  TextField(
                    key: const ValueKey('campo-codigo-activar-dos-pasos'),
                    controller: _codigo,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: context.textos.loginEtiquetaCodigo,
                      counterText: '',
                    ),
                    onSubmitted: (_) => _activar(),
                  )
                else
                  CampoClave(
                    key: const ValueKey('campo-clave-activar-dos-pasos'),
                    etiqueta: context.textos.comunContrasena,
                    placeholder: context.textos.comunTuContrasenaActual,
                    controller: _clave,
                    habilitado: !modelo.procesando,
                    autofillHints: const [AutofillHints.password],
                    onSubmitted: (_) => _enviarCodigo(),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: modelo.procesando
                  ? null
                  : () => Navigator.of(context).pop(),
              child: Text(context.textos.comunCancelar),
            ),
            FilledButton(
              key: const ValueKey('boton-confirmar-activar-dos-pasos'),
              onPressed: modelo.procesando
                  ? null
                  : (pideCodigo ? _activar : _enviarCodigo),
              child: Text(
                pideCodigo
                    ? context.textos.dosPasosActivar
                    : context.textos.dosPasosEnviarCodigo,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DialogoDesactivar extends StatefulWidget {
  const _DialogoDesactivar({required this.modelo});

  final DosPasosViewModel modelo;

  @override
  State<_DialogoDesactivar> createState() => _DialogoDesactivarState();
}

class _DialogoDesactivarState extends State<_DialogoDesactivar> {
  final _clave = TextEditingController();

  @override
  void dispose() {
    _clave.dispose();
    super.dispose();
  }

  Future<void> _desactivar() async {
    final desactivada = await widget.modelo.desactivar(_clave.text);
    if (desactivada && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.modelo,
      builder: (context, _) {
        final modelo = widget.modelo;
        return AlertDialog(
          title: Text(context.textos.dosPasosDesactivarTitulo),
          content: SizedBox(
            width: AppTheme.anchoFormulario,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.textos.dosPasosDesactivarExplicacion,
                  style: AppTheme.textoAyudaCampo,
                ),
                if (modelo.error case final error?) ...[
                  const SizedBox(height: AppTheme.espacioMd),
                  BannerErrorSesion(mensaje: error),
                ],
                const SizedBox(height: AppTheme.espacioMd),
                CampoClave(
                  key: const ValueKey('campo-clave-desactivar-dos-pasos'),
                  etiqueta: context.textos.comunContrasena,
                  placeholder: context.textos.comunTuContrasenaActual,
                  controller: _clave,
                  habilitado: !modelo.procesando,
                  autofillHints: const [AutofillHints.password],
                  onSubmitted: (_) => _desactivar(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: modelo.procesando
                  ? null
                  : () => Navigator.of(context).pop(),
              child: Text(context.textos.comunCancelar),
            ),
            FilledButton(
              key: const ValueKey('boton-confirmar-desactivar-dos-pasos'),
              onPressed: modelo.procesando ? null : _desactivar,
              child: Text(context.textos.dosPasosDesactivar),
            ),
          ],
        );
      },
    );
  }
}
