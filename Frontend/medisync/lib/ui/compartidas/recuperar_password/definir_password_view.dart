import 'package:flutter/material.dart';

import '../../componentes/banner_mensaje.dart';
import '../../componentes/boton_principal.dart';
import '../../componentes/campo_clave.dart';
import '../../estilos/app_theme.dart';
import '../iniciar_sesion/componentes/banner_error_sesion.dart';
import '../perfil/cambiar_password_view_model.dart';
import 'recuperar_password_view_model.dart';
import '../../../l10n/idioma_app.dart';

/// Textos y claves de widget que distinguen cada pantalla de
/// [PantallaDefinirPassword] (restablecer en RF-04, activar en RF-27).
///
/// Los campos son del idioma en uso: se arma en cada `build`.
class TextosDefinirPassword {
  TextosDefinirPassword({
    required this.titulo,
    required this.subtitulo,
    required this.textoExito,
    required this.textoBoton,
    String? etiquetaCampo,
    String? placeholderCampo,
    String? etiquetaConfirmacion,
    String? placeholderConfirmacion,
    required this.prefijoClaves,
    required this.claveBoton,
  }) : etiquetaCampo = etiquetaCampo ?? textosActuales.claveNuevaEtiqueta,
       placeholderCampo =
           placeholderCampo ?? textosActuales.claveNuevaPlaceholder,
       etiquetaConfirmacion =
           etiquetaConfirmacion ?? textosActuales.claveNuevaConfirmarEtiqueta,
       placeholderConfirmacion =
           placeholderConfirmacion ??
           textosActuales.claveNuevaConfirmarPlaceholder;

  final String titulo;
  final String subtitulo;
  final String textoExito;
  final String textoBoton;
  final String etiquetaCampo;
  final String placeholderCampo;
  final String etiquetaConfirmacion;
  final String placeholderConfirmacion;

  /// Prefijo de las claves de los campos: `campo-<prefijo>-nueva` y
  /// `campo-<prefijo>-confirmacion`.
  final String prefijoClaves;
  final String claveBoton;
}

/// Pantalla pública que abre un enlace del correo con `?token=` y define una
/// contraseña con él. El [modelo] decide qué endpoint se llama; esta vista
/// solo arma la tarjeta, el formulario y los estados de éxito y enlace
/// inválido.
class PantallaDefinirPassword extends StatefulWidget {
  const PantallaDefinirPassword({
    super.key,
    required this.crearModelo,
    required this.textos,
    required this.onIrAlInicio,
  });

  /// Se llama una sola vez; la pantalla se encarga de liberar el modelo.
  final DefinirPasswordViewModel Function() crearModelo;
  final TextosDefinirPassword textos;

  /// Navega al inicio público (desde ahí se inicia sesión).
  final VoidCallback onIrAlInicio;

  @override
  State<PantallaDefinirPassword> createState() =>
      _PantallaDefinirPasswordState();
}

class _PantallaDefinirPasswordState extends State<PantallaDefinirPassword> {
  late final _modelo = widget.crearModelo();
  final _nueva = TextEditingController();
  final _confirmacion = TextEditingController();

  @override
  void dispose() {
    _modelo.dispose();
    _nueva.dispose();
    _confirmacion.dispose();
    super.dispose();
  }

  void _enviar() =>
      _modelo.definir(nueva: _nueva.text, confirmacion: _confirmacion.text);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.paleta(context).fondo,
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
                    color: AppTheme.paleta(context).superficie,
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
    final textos = widget.textos;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          textos.titulo,
          textAlign: TextAlign.center,
          style: AppTheme.tituloTarjetaModal,
        ),
        const SizedBox(height: AppTheme.espacioSm),
        Text(
          textos.subtitulo,
          textAlign: TextAlign.center,
          style: AppTheme.subtituloTarjetaModal,
        ),
        const SizedBox(height: AppTheme.espacioLg),
        if (_modelo.exito) ...[
          BannerMensaje(tipo: TipoBanner.exito, texto: textos.textoExito),
          const SizedBox(height: AppTheme.espacioLg),
          BotonPrincipal(
            key: const Key('boton-ir-al-inicio'),
            texto: context.textos.comunIrAlInicio,
            onPressed: widget.onIrAlInicio,
          ),
        ] else if (!_modelo.enlaceValido) ...[
          BannerErrorSesion(mensaje: _modelo.mensajeEnlaceInvalido),
          const SizedBox(height: AppTheme.espacioLg),
          BotonPrincipal(
            key: const Key('boton-ir-al-inicio'),
            texto: context.textos.comunIrAlInicio,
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
                  key: Key('campo-${textos.prefijoClaves}-nueva'),
                  etiqueta: textos.etiquetaCampo,
                  placeholder: textos.placeholderCampo,
                  ayuda: context.textos.claveAyudaMinimo(
                    CambiarPasswordViewModel.largoMinimo,
                  ),
                  controller: _nueva,
                  habilitado: !_modelo.enviando,
                  autofillHints: const [AutofillHints.newPassword],
                  onChanged: (_) => _modelo.descartarBanner(),
                ),
                const SizedBox(height: AppTheme.espacioMd),
                CampoClave(
                  key: Key('campo-${textos.prefijoClaves}-confirmacion'),
                  etiqueta: textos.etiquetaConfirmacion,
                  placeholder: textos.placeholderConfirmacion,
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
              texto: context.textos.comunCancelar,
              onPressed: _modelo.enviando ? null : widget.onIrAlInicio,
            ),
            principal: BotonPrincipal(
              key: Key(textos.claveBoton),
              texto: textos.textoBoton,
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
