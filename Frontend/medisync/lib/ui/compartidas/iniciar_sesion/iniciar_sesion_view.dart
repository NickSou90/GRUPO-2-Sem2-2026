import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/repositories/sesion_repo.dart';
import '../../../data/repositories/sesion_repo_demo.dart';
import '../../../data/repositories/sesion_repo_http.dart';
import '../../../data/services/api_client.dart';
import '../../../data/services/sesion_actual.dart';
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

/// CU 1.1: abre el inicio de sesión como pop-up (§2.1 del plan, visual del
/// mock) con el wiring real: [sesion] le da a la vista el repo real HTTP o
/// demo (§7.5) y [repositorio] queda para tests/fakes.
///
/// Dialog transparente (`elevation: 0`): la sombra la aporta la `Tarjeta`;
/// el scroll y los márgenes son responsabilidad del dialog para que la
/// tarjeta scrollee en pantallas angostas (320px) sin overflow.
Future<void> mostrarIniciarSesion(
  BuildContext context, {
  required SesionActual? sesion,
  SesionRepo? repositorio,
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(AppTheme.espacioMd),
      constraints: const BoxConstraints(maxWidth: AppTheme.anchoFormulario),
      child: SingleChildScrollView(
        child: IniciarSesionView(
          sesion: sesion,
          repositorio: repositorio,
          onCerrar: () => Navigator.of(dialogContext).pop(),
        ),
      ),
    ),
  );
}

/// CU 1.1 — contenido de tarjeta del inicio de sesión (mock-up F1, §5.3 del
/// plan). Se monta dentro de un `Dialog` vía [mostrarIniciarSesion]; sin
/// `Scaffold`: el scrim del dialog y el scroll los aporta el contenedor.
///
/// M2: conectada al [IniciarSesionViewModel] (`ListenableBuilder`): envío con
/// estado `ingresando`, banner de error, chips que rellenan el formulario y
/// redirección por perfil tras el éxito (§8.2).
/// M3: al recibir [sesion] (§7.5) usa el repo real [SesionRepoHttp] (token
/// vía [TokenProviderSesion]) y guarda la sesión en `SesionActual` antes de
/// redirigir; sin [sesion] sigue demo (`SesionRepoDemo`).
class IniciarSesionView extends StatefulWidget {
  const IniciarSesionView({
    super.key,
    this.sesion,
    this.repositorio,
    this.onCerrar,
  });

  /// M3: sesión del app (§7.5) guardada tras el login; `null` en tests/demos
  /// aislados (la vista usa entonces SOLO el repo inyectado/demo).
  final SesionActual? sesion;

  /// Inyección para tests (fake) y futuras variantes; default = demo (M2),
  /// real a partir de M3 según `sesion`.
  final SesionRepo? repositorio;

  /// En el pop-up el dialog la conecta a `Navigator.pop`; al montar la vista
  /// sin dialog (tests) el cierre por defecto es seguro (no-op si no hay
  /// nada que popear).
  final VoidCallback? onCerrar;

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
      repositorio: widget.repositorio ??
          (widget.sesion != null
              ? SesionRepoHttp(
                  api: ApiClient(tokenProvider: TokenProviderSesion(widget.sesion!)),
                )
              : const SesionRepoDemo()),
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
      // §8.2/§7.5 del plan, en este orden: ① se GUARDA la sesión del app
      // (M3; `null` en tests aislados), ② se cierra el pop-up (no-op seguro
      // en montajes sin dialog, ej. tests) y ③ se redirige por el perfil
      // devuelto por el backend.
      widget.sesion?.guardar(sesion);
      // Solo popea si ESTE dialog sigue encima: blindaje contra la carrera
      // de cerrar el pop-up (✕/barrera) mientras un request el vuelo llega
      // tarde; evita un pop redundante sobre la animación de cierre.
      final dialogoAlFrente = ModalRoute.of(context)?.isCurrent ?? false;
      if (dialogoAlFrente && Navigator.of(context).canPop()) {
        Navigator.of(context).maybePop();
      }
      context.goNamed(rutaInicioDePerfil(sesion.perfil).name);
    });
  }

  /// ✕ de la cabecera: cierra el pop-up. [IniciarSesionView.onCerrar] (el
  /// dialog la conecta a `pop`); default protegido con `canPop()` para los
  /// harness de tests que montan la vista sin dialog.
  void _cerrar() {
    final cerrar = widget.onCerrar;
    if (cerrar != null) {
      cerrar();
      return;
    }
    if (Navigator.of(context).canPop()) Navigator.of(context).maybePop();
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
        // Contenido de tarjeta sin Scaffold: el `SingleChildScrollView` y el
        // padding exterior son responsabilidad del `Dialog` de
        // [mostrarIniciarSesion] (§3.1 del plan).
        return Tarjeta(
          padding: const EdgeInsets.all(AppTheme.espacioLg),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Fila de título de la ventana con cierre ✕ (mock §2.1).
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        TextosIniciarSesion.tituloVentana,
                        style: AppTheme.tituloTarjetaModal,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cerrar',
                      icon: const Icon(Icons.close),
                      onPressed: _cerrar,
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.espacioMd),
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
        );
      },
    );
  }
}
