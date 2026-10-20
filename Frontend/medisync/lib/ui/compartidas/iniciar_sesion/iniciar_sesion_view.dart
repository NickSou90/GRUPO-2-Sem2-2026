import 'package:flutter/material.dart';

import '../../componentes/boton_principal.dart';
import '../../componentes/campo_formulario.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import 'iniciar_sesion_view_model.dart';

Future<void> mostrarIniciarSesion(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(AppTheme.espacioMd),
      constraints: const BoxConstraints(maxWidth: AppTheme.anchoFormulario),
      child: SingleChildScrollView(
        child: IniciarSesionView(onCerrar: () => Navigator.of(context).pop()),
      ),
    ),
  );
}

class IniciarSesionView extends StatefulWidget {
  const IniciarSesionView({super.key, this.onCerrar});

  final VoidCallback? onCerrar;

  @override
  State<IniciarSesionView> createState() => _IniciarSesionViewState();
}

class _IniciarSesionViewState extends State<IniciarSesionView> {
  final _formKey = GlobalKey<FormState>();
  final _viewModel = IniciarSesionViewModel();

  void _enviar() {
    if (_formKey.currentState!.validate()) {
      FocusScope.of(context).unfocus();
      _viewModel.simularIngreso();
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
                    'Iniciar sesión',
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
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _enviar(),
              validator: (valor) => valor == null || valor.isEmpty
                  ? 'Ingresá una contraseña.'
                  : null,
            ),
            const SizedBox(height: AppTheme.espacioLg),
            BotonPrincipal(texto: 'Ingresar', onPressed: _enviar),
            ListenableBuilder(
              listenable: _viewModel,
              builder: (context, _) => _viewModel.enviado
                  ? const Padding(
                      padding: EdgeInsets.only(top: AppTheme.espacioMd),
                      child: Text(
                        'Inicio de sesión simulado. No se inició una sesión real.',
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
