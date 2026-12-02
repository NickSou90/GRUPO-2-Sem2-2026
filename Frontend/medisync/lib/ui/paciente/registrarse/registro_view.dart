import 'dart:async';

import 'package:flutter/material.dart';

import '../../../data/repositories/registro_paciente_repo.dart';
import '../../../data/services/api_client.dart';
import '../../../data/services/token_provider.dart';
import '../../componentes/boton_principal.dart';
import '../../componentes/campo_formulario.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import 'registro_view_model.dart';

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
                      child: Text('Registrarse', style: AppTheme.tituloSeccion),
                    ),
                    if (widget.onCerrar != null)
                      IconButton(
                        tooltip: 'Cerrar',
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
                  const Text('Cuenta creada', style: AppTheme.tituloSeccion),
                  const SizedBox(height: AppTheme.espacioSm),
                  const Text(
                    'Te registraste con éxito. Para acceder a tu cuenta, inicia sesión con tu correo y contraseña.',
                  ),
                  if (widget.onCerrar != null) ...[
                    const SizedBox(height: AppTheme.espacioLg),
                    BotonPrincipal(texto: 'Listo', onPressed: widget.onCerrar),
                  ],
                ] else ...[
                  const SizedBox(height: AppTheme.espacioSm),
                  const Text('Completa el formulario para crear tu cuenta.'),
                  const SizedBox(height: AppTheme.espacioLg),
                  CampoFormulario(
                    etiqueta: 'Cédula de identidad',
                    habilitado: !_viewModel.enviando,
                    ayuda: 'Ingresa 7 u 8 dígitos, sin puntos ni guiones.',
                    icono: Icons.person_outline,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    onSaved: (valor) => _ci = valor!.trim(),
                    validator: (valor) =>
                        !RegExp(r'^\d{7,8}$').hasMatch(valor?.trim() ?? '')
                        ? 'Ingresa una cédula de 7 u 8 dígitos.'
                        : null,
                  ),
                  const SizedBox(height: AppTheme.espacioMd),
                  CampoFormulario(
                    etiqueta: 'Correo electrónico',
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
                        : 'Ingresa un correo válido.',
                  ),
                  const SizedBox(height: AppTheme.espacioMd),
                  CampoFormulario(
                    etiqueta: 'Contraseña',
                    habilitado: !_viewModel.enviando,
                    autofillHints: const [AutofillHints.newPassword],
                    icono: Icons.lock_outline,
                    ocultarTexto: true,
                    textInputAction: TextInputAction.next,
                    onChanged: (valor) => _contrasena = valor,
                    onSaved: (valor) => _contrasena = valor!,
                    validator: (valor) => (valor?.length ?? 0) < 8
                        ? 'Ingresa al menos 8 caracteres.'
                        : null,
                  ),
                  const SizedBox(height: AppTheme.espacioMd),
                  CampoFormulario(
                    etiqueta: 'Confirmar contraseña',
                    habilitado: !_viewModel.enviando,
                    autofillHints: const [AutofillHints.newPassword],
                    icono: Icons.lock_outline,
                    ocultarTexto: true,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _enviar(),
                    validator: (valor) => valor == null || valor.isEmpty
                        ? 'Confirma tu contraseña.'
                        : valor != _contrasena
                        ? 'Las contraseñas no coinciden.'
                        : null,
                  ),
                  const SizedBox(height: AppTheme.espacioLg),
                  BotonPrincipal(
                    texto: _viewModel.enviando
                        ? 'Creando cuenta…'
                        : 'Crear cuenta',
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
