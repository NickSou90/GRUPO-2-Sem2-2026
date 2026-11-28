import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;

import '../../../../data/repositories/sesion_repo.dart';
import '../../../../data/repositories/sesion_repo_demo.dart';
import '../../../../data/repositories/sesion_repo_http.dart';
import '../../../../data/services/api_client.dart';
import '../../../../data/services/sesion_actual.dart';
import '../../../../data/services/token_provider.dart';
import '../../../../domain/models/sesion.dart';
import '../../../../routing/navegacion_movil.dart';
import '../../../../routing/ruta_app.dart';
import '../../../compartidas/iniciar_sesion/componentes/banner_error_sesion.dart';
import '../../../compartidas/iniciar_sesion/componentes/paso_codigo_verificacion.dart';
import '../../../compartidas/iniciar_sesion/iniciar_sesion_view.dart'
    show rutaInicioDePerfil;
import '../../../compartidas/iniciar_sesion/iniciar_sesion_view_model.dart';
import '../../../compartidas/iniciar_sesion/textos_iniciar_sesion.dart';
import '../../../estilos/app_theme.dart';
import '../componentes/tarjeta_auth_movil.dart';
import 'textos_iniciar_sesion_movil.dart';

/// CU 1.1 móvil (plan móvil 1, M3) — pantalla "Iniciar sesión" móvil:
/// auth card de 414px (`TarjetaAuthMovil`, misma condición que el registro
/// móvil, F1/F2) SIN tab bar, con el `IniciarSesionViewModel` de la web.
///
/// LÓGICA: REUSA el `IniciarSesionViewModel` completo de la web (§5 del
/// plan: solo cambia la presentación, no la lógica) y sus validadores del
/// web view (`iniciar_sesion_view.dart`), portados acá. La redirección por
/// perfil es `rutaInicioDePerfil` (single source en carpeta compartida,
/// §8.2: PACIENTE aterriza en el portal del plan móvil 0).
///
/// Wiring (igual al pop-up web Upstream §7.5): [sesion] no-null → repo real
/// `SesionRepoHttp` (token vía `TokenProviderSesion`) y al éxito guarda la
/// sesión en `SesionActual` antes de redirigir; [sesion] null → repo demo
/// (`SesionRepoDemo`) y NO guarda. [repositorio] queda para fakes de test.
class IniciarSesionMovilView extends StatefulWidget {
  const IniciarSesionMovilView({super.key, this.sesion, this.repositorio});

  /// Sesión del app (§7.5): guardada tras el login; `null` en tests/demos
  /// aislados (la vista usa SOLO el repo inyectado/demo).
  final SesionActual? sesion;

  /// Inyección para tests (fakes/demora 0); default según [sesion].
  final SesionRepo? repositorio;

  @override
  State<IniciarSesionMovilView> createState() => _IniciarSesionMovilViewState();
}

class _IniciarSesionMovilViewState extends State<IniciarSesionMovilView> {
  final _formKey = GlobalKey<FormState>();
  final _correoController = TextEditingController();
  final _claveController = TextEditingController();
  late final IniciarSesionViewModel _modelo;

  /// §8.2: refleja la sesión ya redirigida para no navegar dos veces.
  Sesion? _sesionReflejada;

  // Port 1:1 de los validadores del web view (mismos strings de
  // `TextosIniciarSesion`).
  static final RegExp _patronCorreo = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  @override
  void initState() {
    super.initState();
    final usaRepoHttp = widget.repositorio == null && widget.sesion != null;
    _modelo = IniciarSesionViewModel(
      repositorio: widget.repositorio ??
          (usaRepoHttp
              ? SesionRepoHttp(
                  api: ApiClient(tokenProvider: TokenProviderSesion(widget.sesion!)),
                )
              : const SesionRepoDemo()),
      // La app móvil es exclusiva de pacientes: los demás perfiles solo
      // ingresan por la web.
      perfilesPermitidos: const {Perfil.PACIENTE},
      mensajePerfilNoPermitido: TextosIniciarSesionMovil.bannerSoloPacientes,
      // El backend ya abrió la sesión del perfil rechazado: se revoca con SU
      // token (no se guarda en `SesionActual`, así que hay que pasarlo fijo).
      revocarSesionRechazada: usaRepoHttp ? _revocarSesionHttp : null,
    );
    _modelo.addListener(_alCambiarModelo);
  }

  static Future<void> _revocarSesionHttp(Sesion sesion) async {
    final cliente = http.Client();
    final api = ApiClient(
      tokenProvider: TokenProviderFijo(sesion.tokenAcceso),
      cliente: cliente,
    );
    try {
      await SesionRepoHttp(api: api).cerrarSesion();
    } finally {
      cliente.close();
    }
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
      // §8.2/§7.5, en este orden: ① se GUARDA la sesión del app (si la app
      // la inyectó; `null` en tests aislados) y ② se redirige por el perfil.
      widget.sesion?.guardar(sesion);
      context.goNamed(rutaInicioDePerfil(sesion.perfil).name);
    });
  }

  void _enviar() {
    FocusScope.of(context).unfocus();
    if (_formKey.currentState!.validate()) {
      _modelo.ingresar(correo: _correoController.text, clave: _claveController.text);
    }
  }

  String? _validarCorreo(String? valor) {
    final correo = valor?.trim() ?? '';
    return _patronCorreo.hasMatch(correo)
        ? null
        : TextosIniciarSesionMovil.validacionCorreo;
  }

  String? _validarClave(String? valor) {
    return valor == null || valor.isEmpty
        ? TextosIniciarSesionMovil.validacionClave
        : null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.paleta(context).fondo,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.espacioMd,
              vertical: AppTheme.espacioLg,
            ),
            child: ListenableBuilder(
              listenable: _modelo,
              builder: (context, _) => _modelo.esperandoCodigo
                  ? _tarjetaCodigo()
                  : TarjetaAuthMovil(
                titulo: TextosIniciarSesionMovil.titulo,
                subtitulo: TextosIniciarSesionMovil.subtitulo,
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_modelo.banner case final banner?)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppTheme.espacioMd),
                          child: BannerErrorSesion(mensaje: banner),
                        ),
                      _campoEtiqueta(TextosIniciarSesionMovil.etiquetaCorreo),
                      _campoCorreo(),
                      _campoEtiqueta(TextosIniciarSesionMovil.etiquetaClave),
                      _campoContrasenia(),
                      _linkOlvidePassword(),
                      _botonIniciarSesion(),
                      _linkCrearCuenta(),
                      Padding(
                        padding: const EdgeInsets.only(top: AppTheme.espacioMd),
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

  /// Verificación en dos pasos: misma tarjeta, con el código en lugar del
  /// formulario (la lógica es la del `IniciarSesionViewModel` de la web).
  Widget _tarjetaCodigo() => TarjetaAuthMovil(
    titulo: TextosIniciarSesion.tituloCodigo,
    subtitulo: TextosIniciarSesionMovil.subtitulo,
    child: PasoCodigoVerificacion(
      correo: _modelo.correoDelCodigo ?? '',
      cargando: _modelo.ingresando,
      banner: _modelo.banner,
      aviso: _modelo.aviso,
      mostrarTitulo: false,
      onCambio: _modelo.descartarBanner,
      onVerificar: _modelo.verificarCodigo,
      onReenviar: _modelo.reenviarCodigo,
      onVolver: _modelo.volverAlFormulario,
    ),
  );

  /// Etiqueta en bloque del mock (`<label class="form-label">`).
  Widget _campoEtiqueta(String texto) => Padding(
    padding: const EdgeInsets.only(bottom: AppTheme.espacioSm),
    child: Text(texto, style: AppTheme.etiquetaCampo),
  );

  Widget _campoCorreo() => TextFormField(
    key: const ValueKey('campo-correo-login-movil'),
    controller: _correoController,
    keyboardType: TextInputType.emailAddress,
    textInputAction: TextInputAction.next,
    onChanged: (_) => _modelo.descartarBanner(),
    autofillHints: const [AutofillHints.email],
    decoration: const _DecoracionCampo(
      placeholder: TextosIniciarSesionMovil.placeholderCorreo,
    ),
    validator: _validarCorreo,
  );

  Widget _campoContrasenia() => TextFormField(
    key: const ValueKey('campo-contrasenia-login-movil'),
    controller: _claveController,
    obscureText: true,
    textInputAction: TextInputAction.done,
    onChanged: (_) => _modelo.descartarBanner(),
    autofillHints: const [AutofillHints.password],
    decoration: const _DecoracionCampo(
      placeholder: TextosIniciarSesionMovil.placeholderContrasenia,
    ),
    validator: _validarClave,
    onFieldSubmitted: (_) => _enviar(),
  );

  /// RF-04: «¿Olvidó su contraseña?» (derecha, bajo la contraseña) →
  /// `/recuperar-password`, precargando el correo ya escrito. Objetivo
  /// táctil de 48px.
  Widget _linkOlvidePassword() => Align(
    alignment: AlignmentDirectional.centerEnd,
    child: InkWell(
      key: const ValueKey('link-olvide-password-movil'),
      borderRadius: BorderRadius.circular(AppTheme.radioCampo),
      // Fachada móvil (cota de pila): el extra (el correo ya escrito)
      // viaja EXACTO igual, por el param `extra:` de la fachada.
      onTap: () => abrirPantallaMovil(
        context,
        RutaApp.recuperarPassword,
        extra: _correoController.text.trim(),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppTheme.altoTapMinimo),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppTheme.espacioXs),
          child: Center(
            widthFactor: 1,
            child: Text(
              TextosIniciarSesionMovil.olvidePassword,
              style: AppTheme.estiloConPaleta(
                context,
                AppTheme.textoEnlacePrimarioMovil,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  /// Botón primario a ancho completo (48px, mock `.btn-primary.w-100`) con
  /// el spinner del estado `ingresando` del VM.
  Widget _botonIniciarSesion() => Padding(
    padding: const EdgeInsets.fromLTRB(0, AppTheme.espacioMd, 0, AppTheme.espacioSm),
    child: ListenableBuilder(
      listenable: _modelo,
      builder: (context, _) => FilledButton(
        key: const ValueKey('boton-iniciar-sesion-movil'),
        onPressed: _modelo.ingresando ? null : _enviar,
        child: SizedBox(
          height: AppTheme.altoTapMinimo - AppTheme.espacioMd,
          // `Center` acá: el `SizedBox` de 32px fija la altura del botón en
          // 48px, pero un `Text` suelto pinta sus glifos pegados al TOPE de la
          // caja (las constraints apuradas no centran por sí solas) y queda
          // ~7px más arriba del medio real del botón.
          child: Center(
            child: _modelo.ingresando
                ? const _CargandoIngreso()
                : const Text(
                    TextosIniciarSesionMovil.botonIniciarSesion,
                    style: AppTheme.textoBoton,
                  ),
          ),
        ),
      ),
    ),
  );

  /// Pie: "¿Primera vez? **Crear cuenta**" → `/registrarse`. `Wrap` para que
  /// en 320px fluya sin overflow.
  Widget _linkCrearCuenta() => Padding(
    padding: const EdgeInsets.only(top: AppTheme.espacioSm),
    child: Wrap(
      alignment: WrapAlignment.center,
      // Centrados en vertical: la pregunta y el link tienen tamaños de
      // letra distintos y alineados arriba quedaban desnivelados.
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          TextosIniciarSesionMovil.preguntaRegistro,
          style: AppTheme.textoAyudaCampo,
        ),
        const SizedBox(width: AppTheme.espacioXs),
        InkWell(
          key: const ValueKey('link-crear-cuenta-movil'),
          borderRadius: BorderRadius.circular(AppTheme.radioCampo),
          // Fachada móvil (cota de pila; el registro apila sobre el login).
          onTap: () => abrirPantallaMovil(context, RutaApp.registrarse),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.espacioXs,
            ),
            child: Text(
              TextosIniciarSesionMovil.linkCrearCuenta,
              style: AppTheme.estiloConPaleta(
                context,
                AppTheme.textoEnlacePrimarioMovil,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Decoración de los campos: placeholder del mock + objetivo táctil de 48px
/// (`InputDecoration.constraints`). Bordes/colores ya viven en
/// `inputDecorationTheme` de `AppTheme.claro` (nada hardcodeado acá).
class _DecoracionCampo extends InputDecoration {
  const _DecoracionCampo({required String placeholder})
    : super(
        hintText: placeholder,
        constraints: const BoxConstraints(
          minHeight: AppTheme.altoTapMinimo,
        ),
      );
}

/// Spinner del estado `ingresando` dentro del botón (lo centra el `Center`
/// del botón, acá es solo el indicador de 20px).
class _CargandoIngreso extends StatelessWidget {
  const _CargandoIngreso();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 20,
      height: 20,
      child: CircularProgressIndicator(strokeWidth: 2.4),
    );
  }
}
