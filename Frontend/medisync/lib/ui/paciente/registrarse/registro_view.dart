import 'dart:async';

import 'package:flutter/material.dart';

import '../../../data/repositories/registro_paciente_repo.dart';
import '../../../data/services/api_client.dart';
import '../../../data/services/token_provider.dart';
import '../../componentes/boton_principal.dart';
import '../../componentes/campo_formulario.dart';
import '../../componentes/tarjeta.dart';
import '../../compartidas/privacidad/politica_privacidad.dart';
import '../../estilos/app_theme.dart';
import 'registro_view_model.dart';
import '../../../l10n/idioma_app.dart';

Future<void> mostrarRegistro(
  BuildContext context, {
  RegistroPacienteRepository? repositorio,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: AppTheme.transparente,
      elevation: 0,
      insetPadding: const EdgeInsets.all(AppTheme.espacioMd),
      constraints: const BoxConstraints(maxWidth: AppTheme.anchoFormulario),
      child: SingleChildScrollView(
        child: RegistroView(
          repositorio: repositorio,
          onCerrar: () => Navigator.of(context).pop(),
        ),
      ),
    ),
  );
}

class RegistroView extends StatefulWidget {
  const RegistroView({super.key, this.onCerrar, this.repositorio});

  final VoidCallback? onCerrar;
  final RegistroPacienteRepository? repositorio;

  @override
  State<RegistroView> createState() => _RegistroViewState();
}

class _RegistroViewState extends State<RegistroView> {
  final _formKey = GlobalKey<FormState>();
  late final RegistroViewModel _viewModel;

  String _ci = '';
  String _correo = '';
  String _contrasena = '';
  bool _aceptaPrivacidad = false;

  @override
  void initState() {
    super.initState();
    _viewModel = RegistroViewModel(
      repositorio:
          widget.repositorio ??
          RegistroPacienteRepositoryHttp(
            ApiClient(tokenProvider: const TokenProviderAnonimo()),
          ),
    );
  }

  void _enviar() {
    if (_viewModel.enviando || _viewModel.enviado) return;
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      FocusScope.of(context).unfocus();
      unawaited(
        _viewModel.registrar(ci: _ci, correo: _correo, clave: _contrasena),
      );
    }
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) => Tarjeta(
          padding: EdgeInsets.all(
            constraints.maxWidth < AppTheme.anchoFormulario
                ? AppTheme.espacioMd
                : AppTheme.espacioLg,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        textosActuales.pacRegistrarse,
                        style: AppTheme.tituloSeccion,
                      ),
                    ),
                    if (widget.onCerrar != null)
                      IconButton(
                        tooltip: textosActuales.comunCerrar,
                        onPressed: widget.onCerrar,
                        icon: const Icon(Icons.close),
                      ),
                  ],
                ),
                if (_viewModel.enviado) ...[
                  const SizedBox(height: AppTheme.espacioLg),
                  Icon(
                    Icons.check_circle_outline,
                    color: AppTheme.colorConPaleta(context, AppTheme.exito),
                  ),
                  const SizedBox(height: AppTheme.espacioSm),
                  Text(
                    textosActuales.pacCuentaCreada,
                    style: AppTheme.tituloSeccion,
                  ),
                  const SizedBox(height: AppTheme.espacioSm),
                  Text(textosActuales.pacCuentaCreadaDetalle),
                  if (widget.onCerrar != null) ...[
                    const SizedBox(height: AppTheme.espacioLg),
                    BotonPrincipal(
                      texto: textosActuales.comunListo,
                      onPressed: widget.onCerrar,
                    ),
                  ],
                ] else ...[
                  const SizedBox(height: AppTheme.espacioSm),
                  Text(textosActuales.pacRegistroIntro),
                  const SizedBox(height: AppTheme.espacioLg),
                  CampoFormulario(
                    etiqueta: textosActuales.comunCedula,
                    habilitado: !_viewModel.enviando,
                    ayuda: textosActuales.pacCedulaAyuda,
                    icono: Icons.person_outline,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    onSaved: (valor) => _ci = valor!.trim(),
                    validator: (valor) =>
                        !RegExp(r'^\d{7,8}$').hasMatch(valor?.trim() ?? '')
                        ? textosActuales.pacCedulaInvalida
                        : null,
                  ),
                  const SizedBox(height: AppTheme.espacioMd),
                  CampoFormulario(
                    etiqueta: textosActuales.comunCorreoElectronico,
                    habilitado: !_viewModel.enviando,
                    autofillHints: const [AutofillHints.email],
                    icono: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    onSaved: (valor) => _correo = valor!.trim(),
                    validator: (valor) =>
                        (valor?.trim().length ?? 0) <= 254 &&
                            RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                .hasMatch(valor?.trim() ?? '')
                        ? null
                        : textosActuales.pacCorreoInvalido,
                  ),
                  const SizedBox(height: AppTheme.espacioMd),
                  CampoFormulario(
                    etiqueta: textosActuales.comunContrasena,
                    habilitado: !_viewModel.enviando,
                    autofillHints: const [AutofillHints.newPassword],
                    icono: Icons.lock_outline,
                    ocultarTexto: true,
                    textInputAction: TextInputAction.next,
                    onChanged: (valor) => _contrasena = valor,
                    onSaved: (valor) => _contrasena = valor!,
                    validator: (valor) => (valor?.length ?? 0) < 8
                        ? textosActuales.pacClaveMinimo8
                        : null,
                  ),
                  const SizedBox(height: AppTheme.espacioMd),
                  CampoFormulario(
                    etiqueta: textosActuales.pacConfirmarContrasena,
                    habilitado: !_viewModel.enviando,
                    autofillHints: const [AutofillHints.newPassword],
                    icono: Icons.lock_outline,
                    ocultarTexto: true,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _enviar(),
                    validator: (valor) => valor == null || valor.isEmpty
                        ? textosActuales.pacConfirmaContrasena
                        : valor != _contrasena
                        ? textosActuales.pacContrasenasNoCoinciden
                        : null,
                  ),
                  const SizedBox(height: AppTheme.espacioMd),
                  // Ley 18.331 art. 9: consentimiento expreso e informado.
                  FormField<bool>(
                    initialValue: _aceptaPrivacidad,
                    validator: (valor) =>
                        valor == true ? null : textosActuales.privDebesAceptar,
                    builder: (campo) => CasillaPoliticaPrivacidad(
                      valor: campo.value ?? false,
                      error: campo.errorText,
                      onChanged: _viewModel.enviando
                          ? null
                          : (valor) {
                              campo.didChange(valor);
                              _aceptaPrivacidad = valor;
                            },
                    ),
                  ),
                  const SizedBox(height: AppTheme.espacioLg),
                  BotonPrincipal(
                    texto: _viewModel.enviando
                        ? textosActuales.pacCreandoCuenta
                        : textosActuales.pacCrearCuenta,
                    cargando: _viewModel.enviando,
                    onPressed: _enviar,
                  ),
                  if (_viewModel.error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: AppTheme.espacioMd),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          _viewModel.error!,
                          style: AppTheme.textoErrorFormulario,
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
