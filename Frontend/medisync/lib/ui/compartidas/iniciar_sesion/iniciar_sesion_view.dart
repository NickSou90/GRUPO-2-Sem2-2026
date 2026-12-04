import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/repositories/cuenta_repo.dart';
import '../../../data/repositories/cuenta_repo_http.dart';
import '../../../data/repositories/sesion_repo.dart';
import '../../../data/repositories/sesion_repo_http.dart';
import '../../../data/services/api_client.dart';
import '../../../data/services/sesion_actual.dart';
import '../../../domain/models/sesion.dart';
import '../../../routing/ruta_app.dart';
import '../../componentes/boton_degradado.dart';
import '../../componentes/boton_principal.dart';
import '../../componentes/campo_formulario.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import '../../paciente/registrarse/registro_view.dart';
import '../recuperar_password/recuperar_password_view.dart';
import 'componentes/banner_error_sesion.dart';
import 'componentes/cabecera_login.dart';
import 'componentes/enlaces_ayuda_login.dart';
import 'componentes/paso_codigo_verificacion.dart';
import 'iniciar_sesion_view_model.dart';
import 'textos_iniciar_sesion.dart';
import '../../../l10n/idioma_app.dart';

/// §8.2 del plan: tras el éxito la vista redirige según el perfil devuelto
/// (domain no importa routing: el switch vive ACÁ, en la vista).
RutaApp rutaInicioDePerfil(Perfil perfil) => switch (perfil) {
  Perfil.PACIENTE => RutaApp.paciente,
  Perfil.MEDICO => RutaApp.medico,
  Perfil.FUNCIONARIO => RutaApp.funcionario,
  Perfil.ADMINISTRADOR => RutaApp.administrador,
};

/// CU 1.1: abre el inicio de sesión como pop-up con autenticación real HTTP.
/// [repositorio] queda como punto de inyección para tests.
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
/// Usa el repo real [SesionRepoHttp] y guarda la sesión en `SesionActual`
/// antes de redirigir.
class IniciarSesionView extends StatefulWidget {
  const IniciarSesionView({
    super.key,
    this.sesion,
    this.repositorio,
    this.repositorioCuenta,
    this.onCerrar,
    this.embebida = false,
  });

  /// `true` en la pantalla pública: la tarjeta va fija en el hero (sin ✕ ni
  /// logo, título centrado, botón «Ingresar» con fundido y enlaces debajo).
  /// `false`: variante pop-up de [mostrarIniciarSesion].
  final bool embebida;

  /// Sesión del app (§7.5) guardada tras el login.
  final SesionActual? sesion;

  /// Inyección para tests (fake); default = backend HTTP.
  final SesionRepo? repositorio;

  /// RF-04: repo de «¿Olvidó su contraseña?» (fake en tests). Por defecto,
  /// el real HTTP (rutas públicas, sin token).
  final CuentaRepo? repositorioCuenta;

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

  /// Solo en la tarjeta embebida: la contraseña se puede mostrar u ocultar.
  bool _claveOculta = true;

  static final RegExp _patronCorreo = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  @override
  void initState() {
    super.initState();
    _modelo = IniciarSesionViewModel(
      repositorio:
          widget.repositorio ??
          SesionRepoHttp(
            api: ApiClient(
              tokenProvider: TokenProviderSesion(
                widget.sesion ?? SesionActual(),
              ),
            ),
          ),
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
      _modelo.ingresar(
        correo: _correoController.text,
        clave: _claveController.text,
      );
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

  /// RF-04 paso 1: abre el pop-up de recuperación encima del login, con el
  /// correo ya escrito (si lo hay) precargado.
  void _olvidePassword() {
    mostrarRecuperarPassword(
      context,
      repositorio:
          widget.repositorioCuenta ??
          CuentaRepoHttp(
            api: ApiClient(
              tokenProvider: TokenProviderSesion(
                widget.sesion ?? SesionActual(),
              ),
            ),
          ),
      correoInicial: _correoController.text,
    );
  }

  void _registrarse() {
    mostrarRegistro(context);
  }

  Widget _campoCorreo() => CampoFormulario(
    etiqueta: widget.embebida
        ? TextosIniciarSesion.etiquetaCorreoTarjeta
        : TextosIniciarSesion.etiquetaCorreo,
    icono: widget.embebida ? Icons.person_outline : Icons.email_outlined,
    keyboardType: TextInputType.emailAddress,
    textInputAction: TextInputAction.next,
    controller: _correoController,
    onChanged: (_) => _modelo.descartarBanner(),
    validator: _validarCorreo,
  );

  Widget _campoClave() => CampoFormulario(
    etiqueta: TextosIniciarSesion.etiquetaClave,
    icono: Icons.lock_outline,
    ocultarTexto: !widget.embebida || _claveOculta,
    textInputAction: TextInputAction.done,
    controller: _claveController,
    onChanged: (_) => _modelo.descartarBanner(),
    onFieldSubmitted: (_) => _enviar(),
    validator: _validarClave,
    sufijo: widget.embebida
        ? IconButton(
            tooltip: _claveOculta
                ? TextosIniciarSesion.mostrarClave
                : TextosIniciarSesion.ocultarClave,
            icon: Icon(
              _claveOculta
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
            ),
            onPressed: () => setState(() => _claveOculta = !_claveOculta),
          )
        : null,
  );

  /// Tarjeta fija del hero de la pantalla pública: «de vidrio» (blanco
  /// translúcido con el fondo desenfocado detrás), como en el mockup.
  Widget _tarjetaEmbebida() {
    final paleta = AppTheme.paleta(context);
    final oscuro = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
        boxShadow: AppTheme.sombraTarjetaElevada,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: AppTheme.desenfoqueTarjetaVidrio,
            sigmaY: AppTheme.desenfoqueTarjetaVidrio,
          ),
          child: Container(
            key: const ValueKey('tarjeta-login-vidrio'),
            decoration: BoxDecoration(
              gradient: oscuro
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        paleta.fondoVidrio,
                        paleta.superficieElevada,
                      ],
                    )
                  : AppTheme.degradadoTarjetaVidrio,
              borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
              border: Border.all(
                color: oscuro ? paleta.bordeVidrio : AppTheme.bordeTarjetaVidrio,
              ),
            ),
            padding: const EdgeInsets.all(AppTheme.espacioLg),
            child: _formularioEmbebido(),
          ),
        ),
      ),
    );
  }

  /// Sobre el vidrio, textos e íconos más contrastados (ver
  /// [AppTheme.camposVidrio]).
  Widget _formularioEmbebido() => Theme(
    data: AppTheme.camposVidrio(Theme.of(context)),
    child: _modelo.esperandoCodigo
        ? _pasoCodigo()
        : _formularioEmbebidoContenido(),
  );

  /// Verificación en dos pasos: el código reemplaza al formulario en la
  /// misma tarjeta (correo y contraseña quedan en el ViewModel).
  Widget _pasoCodigo() => PasoCodigoVerificacion(
    correo: _modelo.correoDelCodigo ?? '',
    cargando: _modelo.ingresando,
    banner: _modelo.banner,
    aviso: _modelo.aviso,
    onCambio: _modelo.descartarBanner,
    onVerificar: _modelo.verificarCodigo,
    onReenviar: _modelo.reenviarCodigo,
    onVolver: _modelo.volverAlFormulario,
  );

  /// Pop-up en el paso del código: misma fila de título con la ✕.
  Widget _tarjetaPopupCodigo() => Tarjeta(
    padding: const EdgeInsets.all(AppTheme.espacioLg),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                TextosIniciarSesion.tituloVentana,
                style: AppTheme.tituloTarjetaModal,
              ),
            ),
            IconButton(
              tooltip: context.textos.comunCerrar,
              icon: const Icon(Icons.close),
              onPressed: _cerrar,
            ),
          ],
        ),
        const SizedBox(height: AppTheme.espacioMd),
        _pasoCodigo(),
      ],
    ),
  );

  Widget _formularioEmbebidoContenido() => Form(
    key: _formKey,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          TextosIniciarSesion.tituloTarjeta,
          style: AppTheme.tituloTarjetaModal.copyWith(
            color: AppTheme.paleta(context).texto,
          ),
          textAlign: TextAlign.center,
        ),
        if (_modelo.banner != null) ...[
          const SizedBox(height: AppTheme.espacioMd),
          BannerErrorSesion(mensaje: _modelo.banner!),
        ],
        const SizedBox(height: AppTheme.espacioLg),
        _campoCorreo(),
        const SizedBox(height: AppTheme.espacioMd),
        _campoClave(),
        const SizedBox(height: AppTheme.espacioLg),
        BotonDegradado(
          texto: TextosIniciarSesion.accionIngresar,
          cargando: _modelo.ingresando,
          onPressed: _enviar,
        ),
        const SizedBox(height: AppTheme.espacioXs),
        EnlacesAyudaLogin(
          centrado: true,
          colorEnlaces: AppTheme.paleta(context).acentoPublicoBrillante,
          colorTexto: AppTheme.paleta(context).texto,
          onOlvidePassword: _olvidePassword,
          onRegistrarse: _registrarse,
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _modelo,
      builder: (context, _) {
        if (widget.embebida) return _tarjetaEmbebida();
        if (_modelo.esperandoCodigo) return _tarjetaPopupCodigo();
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
                      tooltip: context.textos.comunCerrar,
                      icon: const Icon(Icons.close),
                      onPressed: _cerrar,
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.espacioMd),
                const CabeceraLogin(),
                const SizedBox(height: AppTheme.espacioMd),
                if (_modelo.banner != null) ...[
                  const SizedBox(height: AppTheme.espacioMd),
                  BannerErrorSesion(mensaje: _modelo.banner!),
                ],
                const SizedBox(height: AppTheme.espacioLg),
                _campoCorreo(),
                const SizedBox(height: AppTheme.espacioMd),
                _campoClave(),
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
