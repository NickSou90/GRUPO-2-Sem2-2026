import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/repositories/sesion_repo.dart';
import '../../../data/repositories/sesion_repo_demo.dart';
import '../../../domain/models/sesion.dart';
import '../../../routing/ruta_app.dart';
import '../../componentes/boton_principal.dart';
import '../../componentes/campo_formulario.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import '../../paciente/registrarse/registro_view.dart';
import 'componentes/banner_error_sesion.dart';
import 'componentes/cabecera_login.dart';
import 'componentes/chips_acceso_rapido.dart';
import 'componentes/enlaces_ayuda_login.dart';
import 'iniciar_sesion_view_model.dart';
import 'textos_iniciar_sesion.dart';

/// §8.2 del plan: tras el éxito la vista redirige según el perfil devuelto
/// (domain no importa routing: el switch vive ACÁ, en la vista).
RutaApp rutaInicioDePerfil(Perfil perfil) => switch (perfil) {
      Perfil.PACIENTE => RutaApp.paciente,
      Perfil.MEDICO => RutaApp.medico,
      Perfil.FUNCIONARIO => RutaApp.funcionario,
      Perfil.ADMINISTRADOR => RutaApp.administrador,
    };

/// CU 1.1 — página completa de inicio de sesión (mock-up F1, §5.3 del plan).
///
/// M2: conectada al [IniciarSesionViewModel] (`ListenableBuilder`): envío con
/// estado `ingresando`, banner de error demo (§8.3), chips que rellenan el
/// formulario y redirección por perfil tras el éxito (§8.2, demo).
class IniciarSesionView extends StatefulWidget {
  const IniciarSesionView({super.key, this.repositorio});

  /// M3 suma `this.sesion` (`SesionActual?`): la sesión del app se guarda
  /// tras el login. En M2 el guardado real aún no existe (§6.6 es M3).
  final SesionRepo? repositorio;

  @override
  State<IniciarSesionView> createState() => _IniciarSesionViewState();
}

class _IniciarSesionViewState extends State<IniciarSesionView> {
  final _formKey = GlobalKey<FormState>();
  final _correoController = TextEditingController();
  final _claveController = TextEditingController();
  late final IniciarSesionViewModel _modelo;

  /// §8.2: refleja la sesión ya redirigida para no navegar dos veces.
  Sesion? _sesionReflejada;

  static final RegExp _patronCorreo = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  // creds DEMO del mockup (D-FE1): confirmar con el humano
  static const _accesosRapidoDemo = [
    AccesoRapidoItem(
      etiqueta: 'Paciente',
      icono: Icons.person_outline,
      correo: 'paciente@medisync.com',
      clave: '123',
    ),
    AccesoRapidoItem(
      etiqueta: 'Médico',
      icono: Icons.medical_services_outlined,
      correo: 'medico@medisync.com',
      clave: '123',
    ),
    AccesoRapidoItem(
      etiqueta: 'Funcionario',
      icono: Icons.business_center_outlined,
      correo: 'funcionario@medisync.com',
      clave: '123',
    ),
    AccesoRapidoItem(
      etiqueta: 'Admin',
      icono: Icons.admin_panel_settings_outlined,
      correo: 'admin@medisync.com',
      clave: '123',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _modelo = IniciarSesionViewModel(
      repositorio: widget.repositorio ?? const SesionRepoDemo(),
    );
    _modelo.addListener(_alCambiarModelo);
  }

  @override
  void dispose() {
    _modelo.removeListener(_alCambiarModelo);
    _modelo.dispose();
    _correoController.dispose();
    _claveController.dispose();
    super.dispose();
  }

  void _alCambiarModelo() {
    final sesion = _modelo.sesion;
    if (sesion == null || identical(sesion, _sesionReflejada)) return;
    _sesionReflejada = sesion;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // M2: la vista redirige según el perfil (§8.2) sobre el repo demo.
      // M3 añade acá el guardado real: widget.sesion?.guardar(sesion)
      // (`SesionActual`, §6.6 — todavía no existe en M2).
      context.goNamed(rutaInicioDePerfil(sesion.perfil).name);
    });
  }

  void _enviar() {
    FocusScope.of(context).unfocus();
    if (_formKey.currentState!.validate()) {
      _modelo.ingresar(correo: _correoController.text, clave: _claveController.text);
    }
  }

  void _alSeleccionarAcceso(AccesoRapidoItem acceso) {
    _correoController.text = acceso.correo;
    _claveController.text = acceso.clave;
    // Mock-up: la alerta se esconde al rellenar los campos con un chip.
    _modelo.descartarBanner();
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
    return ListenableBuilder(
      listenable: _modelo,
      builder: (context, _) {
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
                          const SizedBox(height: AppTheme.espacioMd),
                          ChipsAccesoRapido(
                            accesos: _accesosRapidoDemo,
                            onSeleccionar: _alSeleccionarAcceso,
                          ),
                          if (_modelo.banner != null) ...[
                            const SizedBox(height: AppTheme.espacioMd),
                            BannerErrorSesion(mensaje: _modelo.banner!),
                          ],
                          const SizedBox(height: AppTheme.espacioLg),
                          CampoFormulario(
                            etiqueta: TextosIniciarSesion.etiquetaCorreo,
                            icono: Icons.email_outlined,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            controller: _correoController,
                            onChanged: (_) => _modelo.descartarBanner(),
                            validator: _validarCorreo,
                          ),
                          const SizedBox(height: AppTheme.espacioMd),
                          CampoFormulario(
                            etiqueta: TextosIniciarSesion.etiquetaClave,
                            icono: Icons.lock_outline,
                            ocultarTexto: true,
                            textInputAction: TextInputAction.done,
                            controller: _claveController,
                            onChanged: (_) => _modelo.descartarBanner(),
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
                            cargando: _modelo.ingresando,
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
      },
    );
  }
}
