import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/registro_repo.dart';
import '../../../../data/repositories/registro_repo_mock.dart';
import '../../../../data/repositories/sesion_repo_http.dart';
import '../../../../data/services/api_client.dart';
import '../../../../data/services/sesion_actual.dart';
import '../../../../routing/ruta_app.dart';
import '../../../compartidas/iniciar_sesion/componentes/banner_error_sesion.dart';
import '../../../compartidas/privacidad/politica_privacidad.dart';
import '../../../estilos/app_theme.dart';
import '../componentes/tarjeta_auth_movil.dart';
import 'registrarse_movil_view_model.dart';
import 'textos_registrarse_movil.dart';

/// CU 2.1 (plan móvil 1, §2.1) — pantalla "Registrarse" del paciente en
/// móvil, F1 `Mock-Ups-mediSync/src/Paciente/movil/Registrarse`: auth card
/// de 414px (`TarjetaAuthMovil`) SIN tab bar (la auth queda fuera del shell).
///
/// Campos de 48px (`.form-control { min-height: var(--msmov-touch-min) }`
/// del mock): las etiquetas viven FUERA del input (como el `<label>` del
/// mock, no floating labels) y cada input solo lleva placeholder — cédula
/// con teclado numérico + hint, correo, contraseña oculta `••••••••`.
///
/// El mock apila campos → botón primario → link, y la auth card no tiene
/// slot de footer con links, así que botón Y link viven en el `child`
/// (sin tocar el componente compartido del plan 0).
///
/// Banner de error: `BannerErrorSesion` (reutilizado: es genérico, solo
/// recibe el mensaje — no acopla a textos del login). Cartel de éxito,
/// `.alert-success` del mock (fondo `AppTheme.exitoSuave` + texto).
///
/// Flujo feliz (`script.js`): éxito → cartel `¡Cuenta creada con éxito!
/// Redirigiendo...` → [sesionActual.guardar] → `goNamed(RutaApp.paciente)`
/// tras ~1,2 s (Timer cancelado si la vista se descarta).
/// El link "Iniciá sesión" es CALLBACK requerido: la ruta del login móvil
/// se crea en M3 (otra tarea) y el ruteo queda afuera de esta vista.
class RegistrarseMovilView extends StatefulWidget {
  const RegistrarseMovilView({
    super.key,
    required this.alPedirIniciarSesion,
    this.repositorio,
    this.sesionActual,
    this.esperaExito = const Duration(milliseconds: 1200),
  });

  /// Link "Iniciá sesión": la vista móvil de login se crea en M3, así que
  /// el routing queda fuera de esta vista (callback del caller).
  final VoidCallback alPedirIniciarSesion;

  /// Inyección para tests; si no, según [sesionActual] (backend real o demo).
  final RegistroRepo? repositorio;

  /// Sesión del app: con ella el registro va al backend real
  /// ([RegistroRepoHttp]) y el éxito guarda ahí la sesión antes de redirigir
  /// (el guard del portal la necesita). Sin ella (tests/demos aislados) se
  /// usa el demo y solo se redirige como el mock.
  final SesionActual? sesionActual;

  /// Espera del mock entre el cartel y la redirección (~1,2 s); los tests
  /// la acortan. Inyectable porque es TIMING, no estilo.
  final Duration esperaExito;

  @override
  State<RegistrarseMovilView> createState() => _RegistrarseMovilViewState();
}

class _RegistrarseMovilViewState extends State<RegistrarseMovilView> {
  late final RegistrarseMovilViewModel _modelo;
  final _cedula = TextEditingController();
  final _correo = TextEditingController();
  final _contrasenia = TextEditingController();
  Timer? _temporizadorExito;
  // Ley 18.331 art. 9: sin aceptar la política no se puede crear la cuenta.
  bool _aceptaPrivacidad = false;

  @override
  void initState() {
    super.initState();
    final sesion = widget.sesionActual;
    _modelo = RegistrarseMovilViewModel(
      // Igual que el login móvil (§7.5): con la sesión del app el registro
      // va al backend real; sin ella (tests/demos aislados), el demo.
      repositorio:
          widget.repositorio ??
          (sesion != null
              ? RegistroRepoHttp(
                  sesion: SesionRepoHttp(
                    api: ApiClient(tokenProvider: TokenProviderSesion(sesion)),
                  ),
                )
              : const RegistroRepoMock()),
    );
  }

  @override
  void dispose() {
    _temporizadorExito?.cancel();
    _cedula.dispose();
    _correo.dispose();
    _contrasenia.dispose();
    _modelo.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    FocusScope.of(context).unfocus();
    await _modelo.registrar(
      cedula: _cedula.text,
      correo: _correo.text,
      contrasenia: _contrasenia.text,
    );
    if (!mounted) return;
    final sesion = _modelo.sesion;
    if (sesion == null) return; // quedó en error: ya hay banner con el motivo
    // El éxito guarda la sesión demo para el guard del portal (§7.5, F4).
    widget.sesionActual?.guardar(sesion);
    // Mock: cartel verde esperando ~1,2 s antes de redirigir (script.js).
    _temporizadorExito = Timer(widget.esperaExito, () {
      if (!mounted) return;
      context.goNamed(RutaApp.paciente.name);
    });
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
              builder: (context, _) => TarjetaAuthMovil(
                titulo: TextosRegistrarseMovil.titulo,
                subtitulo: TextosRegistrarseMovil.subtitulo,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_modelo.banner case final banner?)
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: AppTheme.espacioMd,
                        ),
                        child: BannerErrorSesion(mensaje: banner),
                      ),
                    if (_modelo.estado == EstadoRegistrarse.exito)
                      const Padding(
                        padding: EdgeInsets.only(bottom: AppTheme.espacioMd),
                        child: _CartelExito(),
                      ),
                    _campoEtiqueta(TextosRegistrarseMovil.etiquetaCedula),
                    _campoHint(TextosRegistrarseMovil.hintCedula),
                    _campoCedula(),
                    _campoEtiqueta(TextosRegistrarseMovil.etiquetaCorreo),
                    _campoCorreo(),
                    _campoEtiqueta(TextosRegistrarseMovil.etiquetaContrasenia),
                    _campoContrasenia(),
                    const SizedBox(height: AppTheme.espacioSm),
                    CasillaPoliticaPrivacidad(
                      valor: _aceptaPrivacidad,
                      onChanged: _modelo.enviando
                          ? null
                          : (valor) =>
                                setState(() => _aceptaPrivacidad = valor),
                    ),
                    _botonCrearCuenta(),
                    _linkIniciarSesion(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Etiqueta en bloque del mock (`<label class="form-label">`).
  Widget _campoEtiqueta(String texto) => Padding(
    padding: const EdgeInsets.only(bottom: AppTheme.espacioSm),
    child: Text(texto, style: AppTheme.etiquetaCampo),
  );

  /// Solo la cédula lleva hint (`.hint-text`, mb-1 antes del input).
  Widget _campoHint(String texto) => Padding(
    padding: const EdgeInsets.only(bottom: AppTheme.espacioXs),
    child: Text(texto, style: AppTheme.textoAyudaCampo),
  );

  /// F1 campo cédula: input de teclado numérico con placeholder
  /// `4.821.934-2`. Máscara ligera: solo se dejan escribir dígitos +
  /// `.`/`-`/espacios; el FORMATO lo valida el repo contra el padrón.
  Widget _campoCedula() => TextFormField(
    key: const ValueKey('campo-cedula-registrarse'),
    controller: _cedula,
    keyboardType: TextInputType.number,
    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.\-\s]'))],
    textInputAction: TextInputAction.next,
    onChanged: (_) => _modelo.descartarBanner(),
    decoration: const _DecoracionCampo(
      placeholder: TextosRegistrarseMovil.placeholderCedula,
    ),
  );

  Widget _campoCorreo() => TextFormField(
    key: const ValueKey('campo-correo-registrarse'),
    controller: _correo,
    keyboardType: TextInputType.emailAddress,
    textInputAction: TextInputAction.next,
    onChanged: (_) => _modelo.descartarBanner(),
    autofillHints: const [AutofillHints.email],
    decoration: _DecoracionCampo(
      placeholder: TextosRegistrarseMovil.placeholderCorreo,
    ),
  );

  Widget _campoContrasenia() => TextFormField(
    key: const ValueKey('campo-contrasenia-registrarse'),
    controller: _contrasenia,
    obscureText: true,
    textInputAction: TextInputAction.done,
    onChanged: (_) => _modelo.descartarBanner(),
    autofillHints: const [AutofillHints.newPassword],
    decoration: const _DecoracionCampo(
      placeholder: TextosRegistrarseMovil.placeholderContrasenia,
    ),
  );

  /// Botón primario a ancho completo (48px, mock `.btn-primary.w-100`).
  Widget _botonCrearCuenta() => ListenableBuilder(
    listenable: _modelo,
    builder: (context, _) => Padding(
      padding: const EdgeInsets.fromLTRB(
        0,
        AppTheme.espacioMd,
        0,
        AppTheme.espacioSm,
      ),
      child: FilledButton(
        key: const ValueKey('boton-crear-cuenta'),
        onPressed: _modelo.enviando || !_aceptaPrivacidad ? null : _enviar,
        child: SizedBox(
          height: AppTheme.altoTapMinimo - AppTheme.espacioMd,
          // `Center` acá: el `SizedBox` de 32px fija la altura del botón en
          // 48px, pero un `Text` suelto pinta sus glifos pegados al TOPE de la
          // caja (las constraints apuradas no centran por sí solas) y queda
          // ~7px más arriba del medio real del botón.
          child: Center(
            child: _modelo.enviando
                ? const _CargandoCreacion()
                : Text(
                    TextosRegistrarseMovil.botonCrearCuenta,
                    style: AppTheme.textoBoton,
                  ),
          ),
        ),
      ),
    ),
  );

  /// F1 pie: "¿Ya tiene cuenta? **Iniciá sesión**". `Wrap` para que en 320px
  /// los dos textos fluyan sin overflow.
  Widget _linkIniciarSesion() => Padding(
    padding: const EdgeInsets.only(top: AppTheme.espacioMd),
    child: Wrap(
      alignment: WrapAlignment.center,
      // Centrados en vertical: pregunta y link tienen tamaños distintos.
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          TextosRegistrarseMovil.promptYaTenesCuenta,
          style: AppTheme.textoAyudaCampo,
        ),
        const SizedBox(width: AppTheme.espacioXs),
        InkWell(
          key: const ValueKey('link-iniciar-sesion-registrarse'),
          borderRadius: BorderRadius.circular(AppTheme.radioCampo),
          // B1: mientras `enviando` el link NO navega — mismo criterio de
          // atomicidad del submit que el botón "Crear cuenta".
          onTap: _modelo.enviando ? null : widget.alPedirIniciarSesion,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.espacioXs),
            child: Text(
              TextosRegistrarseMovil.linkIniciarSesion,
              style: AppTheme.estiloConPaleta(
                context,
                AppTheme.textoEnlacePrimarioMovil,
              ),
            ),
          ),
        ),
        // Altura táctil del link (≥48px) compensando el padding interno.
        const SizedBox(width: AppTheme.espacioXs),
      ],
    ),
  );
}

/// Decoración de los 3 campos: placeholder del mock + objetivo táctil de 48px
/// `min-height` (InputDecoration.constraints). Bordes/colores ya viven en
/// `inputDecorationTheme` de `AppTheme.claro` (nada hardcodeado acá).
class _DecoracionCampo extends InputDecoration {
  const _DecoracionCampo({required String placeholder})
    : super(
        hintText: placeholder,
        constraints: const BoxConstraints(minHeight: AppTheme.altoTapMinimo),
      );
}

/// Spinner del estado `enviando` dentro del botón (lo centra el `Center`
/// del botón, acá es solo el indicador de 20px).
class _CargandoCreacion extends StatelessWidget {
  const _CargandoCreacion();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 20,
      height: 20,
      child: CircularProgressIndicator(strokeWidth: 2.4),
    );
  }
}

/// Cartel de éxito del mock (`.alert-success`): fondo tenue `AppTheme.
/// exitoSuave` + texto `AppTheme.exito` con el mensaje EXACTO de `script.js`
/// mientras corre la espera de 1,2 s.
class _CartelExito extends StatelessWidget {
  const _CartelExito();

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.espacioMd,
        vertical: AppTheme.espacioSm,
      ),
      decoration: BoxDecoration(
        color: esquema.tertiaryContainer,
        borderRadius: BorderRadius.circular(AppTheme.radioCampo),
      ),
      child: Text(
        TextosRegistrarseMovil.cartelExito,
        style: TextStyle(fontSize: 13, color: esquema.onTertiaryContainer),
      ),
    );
  }
}
