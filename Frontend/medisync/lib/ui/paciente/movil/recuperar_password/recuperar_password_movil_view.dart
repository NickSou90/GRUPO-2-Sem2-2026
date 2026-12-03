import 'package:flutter/material.dart';

import '../../../../data/repositories/cuenta_repo.dart';
import '../../../compartidas/iniciar_sesion/componentes/banner_error_sesion.dart';
import '../../../compartidas/recuperar_password/recuperar_password_view.dart'
    show textoEnlaceEnviado;
import '../../../compartidas/recuperar_password/recuperar_password_view_model.dart';
import '../../../componentes/banner_mensaje.dart';
import '../../../componentes/boton_principal.dart';
import '../../../componentes/campo_clave.dart';
import '../../../estilos/app_theme.dart';
import '../componentes/tarjeta_auth_movil.dart';
import '../../../../l10n/idioma_app.dart';

/// RF-04 paso 1 en móvil — pantalla «Recuperar contraseña» (sin tab bar),
/// abierta desde «¿Olvidó su contraseña?» del login móvil.
///
/// REUSA `SolicitarRecuperacionViewModel` de la web (POST
/// /api/auth/recuperar-password); solo cambia la presentación: la auth
/// card de 414px del login/registro móvil en lugar del pop-up. El paso 2
/// (definir la nueva contraseña) se completa desde el enlace del correo.
class RecuperarPasswordMovilView extends StatefulWidget {
  const RecuperarPasswordMovilView({
    super.key,
    required this.repositorio,
    required this.alVolver,
    this.correoInicial = '',
  });

  final CuentaRepo repositorio;

  /// «Volver» / «Volver a iniciar sesión»: regresa al login móvil.
  final VoidCallback alVolver;

  /// Correo ya escrito en el login (se precarga para no tipearlo de nuevo).
  final String correoInicial;

  @override
  State<RecuperarPasswordMovilView> createState() =>
      _RecuperarPasswordMovilViewState();
}

class _RecuperarPasswordMovilViewState
    extends State<RecuperarPasswordMovilView> {
  late final _modelo = SolicitarRecuperacionViewModel(
    repositorio: widget.repositorio,
  );
  late final _correo = TextEditingController(
    text: widget.correoInicial.trim(),
  );

  @override
  void dispose() {
    _modelo.dispose();
    _correo.dispose();
    super.dispose();
  }

  void _enviar() {
    FocusScope.of(context).unfocus();
    _modelo.enviar(_correo.text);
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
                titulo: textosActuales.recuperarTitulo,
                subtitulo:
                    textosActuales.pacRecuperarExplicacion,
                child: _modelo.exito ? _confirmacion() : _formulario(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Confirmación neutra (RNF-09): no revela si la cuenta existe.
  Widget _confirmacion() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      BannerMensaje(tipo: TipoBanner.exito, texto: textoEnlaceEnviado),
      const SizedBox(height: AppTheme.espacioLg),
      _BotonAlto(
        child: BotonPrincipal(
          key: const Key('boton-volver-login-movil'),
          texto: textosActuales.pacVolverIniciarSesion,
          onPressed: widget.alVolver,
        ),
      ),
    ],
  );

  Widget _formulario() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      if (_modelo.banner case final banner?) ...[
        BannerErrorSesion(mensaje: banner),
        const SizedBox(height: AppTheme.espacioMd),
      ],
      Padding(
        padding: EdgeInsets.only(bottom: AppTheme.espacioSm),
        child: Text(textosActuales.comunCorreoElectronico, style: AppTheme.etiquetaCampo),
      ),
      TextField(
        key: const Key('campo-correo-recuperacion-movil'),
        controller: _correo,
        enabled: !_modelo.enviando,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.done,
        autocorrect: false,
        autofillHints: const [AutofillHints.email],
        onChanged: (_) => _modelo.descartarBanner(),
        onSubmitted: (_) => _enviar(),
        decoration: InputDecoration(
          hintText: textosActuales.pacCorreoEjemplo,
          prefixIcon: Icon(Icons.email_outlined),
          constraints: BoxConstraints(minHeight: AppTheme.altoTapMinimo),
        ),
      ),
      const SizedBox(height: AppTheme.espacioLg),
      // Acción principal arriba y «Volver» debajo (patrón apilado < 420px).
      _BotonAlto(
        child: BotonPrincipal(
          key: const Key('boton-enviar-recuperacion-movil'),
          texto: textosActuales.pacEnviarEnlace,
          icono: Icons.send_outlined,
          cargando: _modelo.enviando,
          onPressed: _enviar,
        ),
      ),
      const SizedBox(height: AppTheme.espacioSm),
      _BotonAlto(
        child: BotonSecundario(
          key: const Key('boton-volver-recuperacion-movil'),
          texto: textosActuales.comunVolver,
          onPressed: _modelo.enviando ? null : widget.alVolver,
        ),
      ),
    ],
  );
}

/// Botón con el objetivo táctil mínimo de 48px.
class _BotonAlto extends StatelessWidget {
  const _BotonAlto({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: AppTheme.altoTapMinimo),
    child: child,
  );
}
