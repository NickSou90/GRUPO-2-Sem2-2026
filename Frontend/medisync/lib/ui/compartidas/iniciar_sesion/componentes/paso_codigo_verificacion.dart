import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../componentes/banner_mensaje.dart';
import '../../../componentes/boton_principal.dart';
import '../../../estilos/app_theme.dart';
import '../textos_iniciar_sesion.dart';
import 'banner_error_sesion.dart';

/// Segundo paso del inicio de sesión con verificación en dos pasos: reemplaza
/// al formulario de correo y contraseña dentro de la misma tarjeta (pop-up y
/// tarjeta embebida de la web, y login móvil). La lógica vive en el
/// `IniciarSesionViewModel`; este widget solo junta el código.
class PasoCodigoVerificacion extends StatefulWidget {
  const PasoCodigoVerificacion({
    super.key,
    required this.correo,
    required this.cargando,
    required this.onVerificar,
    required this.onReenviar,
    required this.onVolver,
    this.banner,
    this.aviso,
    this.onCambio,
    this.mostrarTitulo = true,
  });

  /// Correo de destino, parcialmente oculto (lo manda el backend).
  final String correo;
  final bool cargando;
  final ValueChanged<String> onVerificar;
  final VoidCallback onReenviar;
  final VoidCallback onVolver;

  /// Error en español (código incorrecto, vencido, límite de envíos…).
  final String? banner;

  /// Aviso informativo (p. ej. «Le enviamos un código nuevo.»).
  final String? aviso;

  /// Al escribir: la vista descarta el banner, igual que en el formulario.
  final VoidCallback? onCambio;

  /// `false` cuando el contenedor ya muestra su propio título.
  final bool mostrarTitulo;

  @override
  State<PasoCodigoVerificacion> createState() => _PasoCodigoVerificacionState();
}

class _PasoCodigoVerificacionState extends State<PasoCodigoVerificacion> {
  final _codigoController = TextEditingController();

  @override
  void dispose() {
    _codigoController.dispose();
    super.dispose();
  }

  void _verificar() {
    if (widget.cargando) return;
    widget.onVerificar(_codigoController.text);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.mostrarTitulo) ...[
          Text(
            TextosIniciarSesion.tituloCodigo,
            style: AppTheme.tituloTarjetaModal,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppTheme.espacioSm),
        ],
        Text(
          TextosIniciarSesion.explicacionCodigo(widget.correo),
          style: AppTheme.textoAyudaCampo,
          textAlign: TextAlign.center,
        ),
        if (widget.banner case final banner?) ...[
          const SizedBox(height: AppTheme.espacioMd),
          BannerErrorSesion(mensaje: banner),
        ],
        if (widget.aviso case final aviso?) ...[
          const SizedBox(height: AppTheme.espacioMd),
          BannerMensaje(tipo: TipoBanner.informacion, texto: aviso),
        ],
        const SizedBox(height: AppTheme.espacioLg),
        TextField(
          key: const ValueKey('campo-codigo-verificacion'),
          controller: _codigoController,
          autofocus: true,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          textAlign: TextAlign.center,
          maxLength: 6,
          autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: const TextStyle(fontSize: 22, letterSpacing: 8),
          decoration: InputDecoration(
            labelText: TextosIniciarSesion.etiquetaCodigo,
            counterText: '',
            constraints: const BoxConstraints(
              minHeight: AppTheme.altoTapMinimo,
            ),
          ),
          onChanged: (_) => widget.onCambio?.call(),
          onSubmitted: (_) => _verificar(),
        ),
        const SizedBox(height: AppTheme.espacioMd),
        BotonPrincipal(
          key: const ValueKey('boton-verificar-codigo'),
          texto: TextosIniciarSesion.accionVerificar,
          cargando: widget.cargando,
          onPressed: _verificar,
        ),
        const SizedBox(height: AppTheme.espacioSm),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TextButton(
              key: const ValueKey('boton-reenviar-codigo'),
              onPressed: widget.cargando ? null : widget.onReenviar,
              child: Text(TextosIniciarSesion.reenviarCodigo),
            ),
            const Text('·', style: AppTheme.textoAyudaCampo),
            TextButton(
              key: const ValueKey('boton-volver-login'),
              onPressed: widget.cargando ? null : widget.onVolver,
              child: Text(TextosIniciarSesion.volver),
            ),
          ],
        ),
      ],
    );
  }
}
