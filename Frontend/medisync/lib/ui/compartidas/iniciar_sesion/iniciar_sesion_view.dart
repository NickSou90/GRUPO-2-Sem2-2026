import 'package:flutter/material.dart';

import '../../componentes/boton_principal.dart';
import '../../componentes/campo_formulario.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import '../../paciente/registrarse/registro_view.dart';
import 'componentes/banner_error_sesion.dart';
import 'componentes/cabecera_login.dart';
import 'componentes/enlaces_ayuda_login.dart';
import 'textos_iniciar_sesion.dart';

/// CU 1.1 — página completa de inicio de sesión (mock-up F1, §5.3 del plan).
///
/// M1: página visual base con validación local; el submit valida el Form y
/// TODAVÍA no llama a nada (sin repo, sin red).
///
/// Firma final del plan (una para TODA la vida del plan): M2 agrega
/// `repositorio` (`SesionRepo?`, default `SesionRepoDemo`) y M3 agrega
/// `sesion` (`SesionActual?`) cuando existan esos tipos.
class IniciarSesionView extends StatefulWidget {
  const IniciarSesionView({super.key});

  @override
  State<IniciarSesionView> createState() => _IniciarSesionViewState();
}

class _IniciarSesionViewState extends State<IniciarSesionView> {
  final _formKey = GlobalKey<FormState>();

  /// Reservado M2: banner del `IniciarSesionViewModel` (§8.3). En M1 la
  /// página nunca setea un error: se muestra solo si no es null.
  String? _banner;

  static final RegExp _patronCorreo = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  void _enviar() {
    FocusScope.of(context).unfocus();
    if (_formKey.currentState!.validate()) {
      // M2 acá va la llamada al view model: nada cruza a la red todavía.
    }
  }

  String? _validarCorreo(String? valor) {
    final correo = valor?.trim() ?? '';
    return _patronCorreo.hasMatch(correo)
        ? null
        : TextosIniciarSesion.validacionCorreo;
  }

  String? _validarClave(String? valor) {
    return valor == null || valor.isEmpty
        ? TextosIniciarSesion.validacionClave
        : null;
  }

  void _olvidePassword() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(TextosIniciarSesion.avisoProximamentePassword)),
    );
  }

  void _registrarse() {
    mostrarRegistro(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.fondo,
      body: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.espacioXl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppTheme.anchoFormulario,
              ),
              child: Tarjeta(
                padding: const EdgeInsets.all(AppTheme.espacioLg),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const CabeceraLogin(),
                      if (_banner != null) ...[
                        const SizedBox(height: AppTheme.espacioMd),
                        BannerErrorSesion(mensaje: _banner!),
                      ],
                      const SizedBox(height: AppTheme.espacioLg),
                      CampoFormulario(
                        etiqueta: TextosIniciarSesion.etiquetaCorreo,
                        icono: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        validator: _validarCorreo,
                      ),
                      const SizedBox(height: AppTheme.espacioMd),
                      CampoFormulario(
                        etiqueta: TextosIniciarSesion.etiquetaClave,
                        icono: Icons.lock_outline,
                        ocultarTexto: true,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _enviar(),
                        validator: _validarClave,
                      ),
                      const SizedBox(height: AppTheme.espacioXs),
                      EnlacesAyudaLogin(
                        onOlvidePassword: _olvidePassword,
                        onRegistrarse: _registrarse,
                      ),
                      const SizedBox(height: AppTheme.espacioMd),
                      BotonPrincipal(
                        texto: TextosIniciarSesion.accionLogin,
                        cargando: false,
                        onPressed: _enviar,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
