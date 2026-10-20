import 'package:flutter/material.dart';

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
  const RegistroView({super.key, this.onCerrar});

  final VoidCallback? onCerrar;

  @override
  State<RegistroView> createState() => _RegistroViewState();
}

class _RegistroViewState extends State<RegistroView> {
  final _formKey = GlobalKey<FormState>();
  final _viewModel = RegistroViewModel();

  String _contrasena = '';

  void _enviar() {
    if (_formKey.currentState!.validate()) {
      FocusScope.of(context).unfocus();
      _viewModel.simularRegistro();
    }
  }

  @override
  void dispose() {
    _viewModel.dispose();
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
            const Text('Formulario de demostración. Usá datos ficticios.'),
            const SizedBox(height: AppTheme.espacioLg),
            CampoFormulario(
              etiqueta: 'Nombre completo',
              icono: Icons.person_outline,
              textInputAction: TextInputAction.next,
              validator: (valor) => valor == null || valor.trim().isEmpty
                  ? 'Ingresá tu nombre.'
                  : null,
            ),
            const SizedBox(height: AppTheme.espacioMd),
            CampoFormulario(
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
              etiqueta: 'Contraseña',
              icono: Icons.lock_outline,
              ocultarTexto: true,
              textInputAction: TextInputAction.next,
              onChanged: (valor) => _contrasena = valor,
              validator: (valor) => (valor?.length ?? 0) < 6
                  ? 'Ingresá al menos 6 caracteres.'
                  : null,
            ),
            const SizedBox(height: AppTheme.espacioMd),
            CampoFormulario(
              etiqueta: 'Confirmar contraseña',
              icono: Icons.lock_outline,
              ocultarTexto: true,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _enviar(),
              validator: (valor) => valor == null || valor.isEmpty
                  ? 'Confirmá tu contraseña.'
                  : valor != _contrasena
                  ? 'Las contraseñas no coinciden.'
                  : null,
            ),
            const SizedBox(height: AppTheme.espacioLg),
            BotonPrincipal(texto: 'Crear cuenta', onPressed: _enviar),
            ListenableBuilder(
              listenable: _viewModel,
              builder: (context, _) => _viewModel.enviado
                  ? const Padding(
                      padding: EdgeInsets.only(top: AppTheme.espacioMd),
                      child: Text(
                        'Registro simulado. No se creó una cuenta real.',
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
