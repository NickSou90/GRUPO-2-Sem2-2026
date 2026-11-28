import 'package:flutter/material.dart';

import '../../../data/services/api_error.dart';
import '../../componentes/escala_proporcional.dart';
import '../../componentes/panel/fondo_panel.dart';
import '../../componentes/etiqueta_campo_requerida.dart';
import '../../estilos/app_theme.dart';
import '../componentes/navbar_publica.dart';
import 'textos_contacto.dart';

/// Mensaje que arma el formulario de contacto.
typedef MensajeContacto = ({String nombre, String correo, String mensaje});

/// Envío del mensaje de contacto. Debe lanzar si el envío falla; un
/// [ErrorDatosInvalidos] (datos rechazados o límite de mensajes) muestra el
/// mensaje del backend, cualquier otro error el aviso genérico.
typedef EnviarContacto = Future<void> Function(MensajeContacto mensaje);

/// Pantalla pública «Contacto» (antes de iniciar sesión): datos del centro
/// arriba y, debajo, el formulario para dejar una consulta.
///
/// [onEnviar] es el punto de conexión con el backend (`ContactoRepo`, que
/// manda el mensaje al centro y una copia a quien escribió). Sin valor se
/// confirma el mensaje sin enviarlo a ningún lado.
class ContactoView extends StatefulWidget {
  const ContactoView({super.key, this.onSeleccionar, this.onEnviar});

  /// Enlaces «Inicio» / «Novedades» de la barra pública.
  final ValueChanged<SeccionPublica>? onSeleccionar;

  final EnviarContacto? onEnviar;

  @override
  State<ContactoView> createState() => _ContactoViewState();
}

class _ContactoViewState extends State<ContactoView> {
  static final RegExp _patronCorreo = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  final _formulario = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _correo = TextEditingController();
  final _mensaje = TextEditingController();
  bool _enviando = false;

  @override
  void dispose() {
    _nombre.dispose();
    _correo.dispose();
    _mensaje.dispose();
    super.dispose();
  }

  String? _requerido(String? valor, String error) =>
      (valor ?? '').trim().isEmpty ? error : null;

  String? _validarCorreo(String? valor) {
    final correo = (valor ?? '').trim();
    if (correo.isEmpty) return TextosContacto.errorCorreoVacio;
    if (!_patronCorreo.hasMatch(correo)) {
      return TextosContacto.errorCorreoInvalido;
    }
    return null;
  }

  Future<void> _enviar() async {
    if (_enviando) return;
    if (!(_formulario.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() => _enviando = true);
    final mensajero = ScaffoldMessenger.maybeOf(context);
    var exito = true;
    var aviso = TextosContacto.envioExitoso;
    try {
      await widget.onEnviar?.call((
        nombre: _nombre.text.trim(),
        correo: _correo.text.trim(),
        mensaje: _mensaje.text.trim(),
      ));
    } on ErrorDatosInvalidos catch (error) {
      exito = false;
      aviso = error.mensajeDeBackend;
    } catch (_) {
      exito = false;
      aviso = TextosContacto.envioFallido;
    }
    if (!mounted) return;
    setState(() => _enviando = false);
    if (exito) {
      _nombre.clear();
      _correo.clear();
      _mensaje.clear();
      _formulario.currentState?.reset();
    }
    mensajero
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(aviso)));
  }

  @override
  Widget build(BuildContext context) {
    final oscuro = Theme.of(context).brightness == Brightness.dark;
    return EscalaProporcional(
      anchoDiseno: AppTheme.anchoDisenoPublico,
      escalaMaxima: AppTheme.escalaMaximaPublica,
      child: Theme(
        data: AppTheme.temaInicio(oscuro: oscuro, publico: true),
        child: Scaffold(
          backgroundColor: AppTheme.paleta(context).superficie,
          appBar: NavbarPublica(
            onSeleccionar: widget.onSeleccionar,
            // Ya se está en «Contacto»: la píldora no hace nada.
            onContacto: () {},
          ),
          body: FondoPunteado(
            child: SafeArea(
              child: SingleChildScrollView(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final ancho = constraints.maxWidth;
                    final compacta = ancho < AppTheme.anchoTarjetaCompacta;
                    final margen = compacta
                        ? AppTheme.espacioMd
                        : AppTheme.espacioLg;
                    return Center(
                      child: SizedBox(
                        width: AppTheme.anchoContenidoPublico(ancho),
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            margen,
                            AppTheme.espacioXl,
                            margen,
                            AppTheme.espacioXl,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const _DatosContacto(),
                              const SizedBox(
                                height: AppTheme.espacioXl + AppTheme.espacioLg,
                              ),
                              Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: AppTheme.anchoFormularioContacto,
                                  ),
                                  child: _formularioContacto(
                                    context,
                                    compacta,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _formularioContacto(BuildContext context, bool compacta) {
    final boton = FilledButton(
      key: const ValueKey('contacto-enviar'),
      onPressed: _enviando ? null : _enviar,
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, AppTheme.altoPildoraBarraPublica + 8),
        padding: const EdgeInsets.symmetric(horizontal: AppTheme.espacioLg),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radioCampo),
        ),
      ),
      child: _enviando
          ?  SizedBox.square(
              dimension: AppTheme.iconoTamanoChipHero,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppTheme.paleta(context).superficie,
              ),
            )
          : const Text(TextosContacto.botonEnviar),
    );

    return Form(
      key: _formulario,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            TextosContacto.titulo,
            style: AppTheme.estiloConPaleta(
              context,
              compacta
                  ? AppTheme.tituloContactoCompacto
                  : AppTheme.tituloContacto,
            ),
          ),
          const SizedBox(height: AppTheme.espacioSm),
          const Text(
            TextosContacto.subtitulo,
            style: AppTheme.subtituloTarjetaModal,
          ),
          const SizedBox(height: AppTheme.espacioLg),
          _CampoContacto(
            clave: 'contacto-nombre',
            etiqueta: TextosContacto.campoNombre,
            ayuda: TextosContacto.ayudaNombre,
            controller: _nombre,
            habilitado: !_enviando,
            autofillHints: const [AutofillHints.name],
            textInputAction: TextInputAction.next,
            validator: (v) => _requerido(v, TextosContacto.errorNombre),
          ),
          const SizedBox(height: AppTheme.espacioMd),
          _CampoContacto(
            clave: 'contacto-correo',
            etiqueta: TextosContacto.campoCorreo,
            ayuda: TextosContacto.ayudaCorreo,
            controller: _correo,
            habilitado: !_enviando,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.next,
            validator: _validarCorreo,
          ),
          const SizedBox(height: AppTheme.espacioMd),
          _CampoContacto(
            clave: 'contacto-mensaje',
            etiqueta: TextosContacto.campoMensaje,
            ayuda: TextosContacto.ayudaMensaje,
            controller: _mensaje,
            habilitado: !_enviando,
            lineas: AppTheme.lineasMensajeContacto,
            keyboardType: TextInputType.multiline,
            validator: (v) => _requerido(v, TextosContacto.errorMensaje),
          ),
          const SizedBox(height: AppTheme.espacioLg),
          // En pantallas angostas el botón ocupa todo el ancho.
          if (compacta)
            boton
          else
            Align(alignment: Alignment.centerLeft, child: boton),
        ],
      ),
    );
  }
}

/// Recuadro con los datos del centro: tres columnas separadas por líneas
/// verticales; en pantallas angostas se apilan.
class _DatosContacto extends StatelessWidget {
  const _DatosContacto();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columnas =
            constraints.maxWidth >= AppTheme.anchoInfoContactoTresColumnas;
        final items = [
          for (final (icono, rotulo, valor) in TextosContacto.datos)
            _DatoContacto(icono: icono, rotulo: rotulo, valor: valor),
        ];
        return Container(
          decoration: BoxDecoration(
            color: AppTheme.paleta(context).superficie,
            borderRadius: BorderRadius.circular(AppTheme.radio),
            border: Border.all(color: AppTheme.paleta(context).borde),
          ),
          padding: const EdgeInsets.symmetric(vertical: AppTheme.espacioSm),
          child: columnas
              ? IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < items.length; i++) ...[
                        if (i > 0)
                           VerticalDivider(
                            width: 1,
                            thickness: 1,
                            color: AppTheme.paleta(context).borde,
                          ),
                        Expanded(child: items[i]),
                      ],
                    ],
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < items.length; i++) ...[
                      if (i > 0)
                         Divider(
                          height: 1,
                          thickness: 1,
                          indent: AppTheme.espacioLg,
                          endIndent: AppTheme.espacioLg,
                          color: AppTheme.paleta(context).borde,
                        ),
                      items[i],
                    ],
                  ],
                ),
        );
      },
    );
  }
}

class _DatoContacto extends StatelessWidget {
  const _DatoContacto({
    required this.icono,
    required this.rotulo,
    required this.valor,
  });

  final IconData icono;
  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.espacioMd,
        vertical: AppTheme.espacioMd,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icono,
            size: AppTheme.iconoTamanoInfoContacto,
            color: AppTheme.colorConPaleta(
              context,
              AppTheme.publicoTealOscuro,
            ),
          ),
          const SizedBox(height: AppTheme.espacioSm),
          Text(
            rotulo,
            textAlign: TextAlign.center,
            style: AppTheme.estiloConPaleta(
              context,
              AppTheme.rotuloInfoContacto,
            ),
          ),
          const SizedBox(height: AppTheme.espacioSm),
          SelectableText(
            valor,
            textAlign: TextAlign.center,
            style: AppTheme.estiloConPaleta(
              context,
              AppTheme.valorInfoContacto,
            ),
          ),
        ],
      ),
    );
  }
}

/// Campo con la etiqueta arriba y asterisco de obligatorio.
class _CampoContacto extends StatelessWidget {
  const _CampoContacto({
    required this.clave,
    required this.etiqueta,
    required this.ayuda,
    required this.controller,
    required this.validator,
    required this.habilitado,
    this.lineas = 1,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
  });

  final String clave;
  final String etiqueta;
  final String ayuda;
  final TextEditingController controller;
  final FormFieldValidator<String> validator;
  final bool habilitado;
  final int lineas;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EtiquetaCampoRequerida(texto: etiqueta),
        const SizedBox(height: AppTheme.espacioSm),
        TextFormField(
          key: ValueKey(clave),
          controller: controller,
          enabled: habilitado,
          minLines: lineas,
          maxLines: lineas == 1 ? 1 : null,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          autofillHints: autofillHints,
          decoration: InputDecoration(hintText: ayuda),
          validator: validator,
        ),
      ],
    );
  }
}
