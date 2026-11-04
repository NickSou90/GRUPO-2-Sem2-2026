import 'dart:async';

import 'package:flutter/material.dart';

import '../../../data/repositories/registro_paciente_repo.dart';
import '../../../data/services/api_client.dart';
import '../../../data/services/sesion_actual.dart';
import '../../componentes/boton_principal.dart';
import '../../componentes/campo_formulario.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import 'registro_view_model.dart';

Future<void> mostrarRegistro(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(AppTheme.espacioMd),
      constraints: const BoxConstraints(maxWidth: AppTheme.anchoFormulario),
      child: SingleChildScrollView(
        child: RegistroView(onCerrar: () => Navigator.of(context).pop()),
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
  final _cedulaController = TextEditingController();
  final _emailController = TextEditingController();
  final _contrasenaController = TextEditingController();
  final _confirmarContrasenaController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _viewModel = RegistroViewModel(
      widget.repositorio ??
          RegistroPacienteRepositoryHttp(
            ApiClient(tokenProvider: TokenProviderSesion(SesionActual())),
          ),
    );
  }

  Future<void> _enviar() async {
    if (_formKey.currentState!.validate()) {
      FocusScope.of(context).unfocus();
      await _viewModel.registrar(
        cedula: _cedulaController.text,
        email: _emailController.text,
        password: _contrasenaController.text,
      );
    }
  }

  @override
  void dispose() {
    _viewModel.dispose();
    _cedulaController.dispose();
    _emailController.dispose();
    _contrasenaController.dispose();
    _confirmarContrasenaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Tarjeta(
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
                    'Registrarse',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                if (widget.onCerrar != null)
                  IconButton(
                    tooltip: 'Cerrar',
                    onPressed: widget.onCerrar,
                    icon: const Icon(Icons.close),
                  ),
              ],
            ),
            const SizedBox(height: AppTheme.espacioSm),
            const Text(
              'Ingresá tu cédula del padrón, correo y contraseña para crear tu cuenta.',
            ),
            const SizedBox(height: AppTheme.espacioLg),
            CampoFormulario(
              controller: _cedulaController,
              etiqueta: 'Cédula de identidad',
              icono: Icons.badge_outlined,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              validator: (valor) =>
                  RegExp(r'^\d{7,8}$').hasMatch(valor?.trim() ?? '')
                  ? null
                  : 'Ingresá una cédula de 7 u 8 dígitos.',
            ),
            const SizedBox(height: AppTheme.espacioMd),
            CampoFormulario(
              controller: _emailController,
              etiqueta: 'Correo electrónico',
              icono: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: (valor) =>
                  RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                      .hasMatch(valor?.trim() ?? '')
                  ? null
                  : 'Ingresá un correo válido.',
            ),
            const SizedBox(height: AppTheme.espacioMd),
            CampoFormulario(
              controller: _contrasenaController,
              etiqueta: 'Contraseña',
              icono: Icons.lock_outline,
              ocultarTexto: true,
              textInputAction: TextInputAction.next,
              validator: (valor) => (valor?.length ?? 0) < 6
                  ? 'Ingresá al menos 6 caracteres.'
                  : null,
            ),
            const SizedBox(height: AppTheme.espacioMd),
            CampoFormulario(
              controller: _confirmarContrasenaController,
              etiqueta: 'Confirmar contraseña',
              icono: Icons.lock_outline,
              ocultarTexto: true,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _enviar(),
              validator: (valor) => valor == null || valor.isEmpty
                  ? 'Confirmá tu contraseña.'
                  : valor != _contrasenaController.text
                  ? 'Las contraseñas no coinciden.'
                  : null,
            ),
            const SizedBox(height: AppTheme.espacioLg),
            ListenableBuilder(
              listenable: _viewModel,
              builder: (context, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  BotonPrincipal(
                    texto: 'Crear cuenta',
                    onPressed: _viewModel.enviando
                        ? null
                        : () => unawaited(_enviar()),
                    cargando: _viewModel.enviando,
                  ),
                  if (_viewModel.mensaje case final mensaje?) ...[
                    const SizedBox(height: AppTheme.espacioMd),
                    Text(
                      mensaje,
                      style: TextStyle(
                        color: _viewModel.exito
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
