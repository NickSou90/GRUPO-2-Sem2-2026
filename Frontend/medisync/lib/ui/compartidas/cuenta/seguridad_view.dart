import 'package:flutter/material.dart';

import '../../../data/repositories/cuenta_repo.dart';
import '../../../data/repositories/cuenta_repo_http.dart';
import '../../../data/repositories/dos_pasos_repo.dart';
import '../../../data/services/api_client.dart';
import '../../../data/services/sesion_actual.dart';
import '../../componentes/pagina_contenido.dart';
import '../../estilos/app_theme.dart';
import '../perfil/cambiar_password_view.dart';
import '../perfil/componentes/seccion_dos_pasos.dart';
import 'tarjeta_cuenta.dart';
import '../../../l10n/idioma_app.dart';

/// «Seguridad» del área de la cuenta (web y móvil): el cambio de contraseña
/// (RF-03) y la verificación en dos pasos. Es el único lugar desde donde se
/// cambia la contraseña con la sesión iniciada.
///
/// Los repos inyectados son para tests; si no, se usan los HTTP reales con
/// el JWT de [sesion].
class SeguridadView extends StatefulWidget {
  const SeguridadView({
    super.key,
    this.sesion,
    this.repositorioCuenta,
    this.repositorioDosPasos,
    this.movil = false,
  });

  static String get titulo => textosActuales.cuentaSeguridad;
  static String get descripcion => textosActuales.cuentaSeguridadDescripcion;

  final SesionActual? sesion;
  final CuentaRepo? repositorioCuenta;
  final DosPasosRepo? repositorioDosPasos;

  /// En móvil el título vive en la cabecera del shell y las tarjetas usan el
  /// estilo móvil.
  final bool movil;

  @override
  State<SeguridadView> createState() => _SeguridadViewState();
}

class _SeguridadViewState extends State<SeguridadView> {
  late final ApiClient _api = ApiClient(
    tokenProvider: TokenProviderSesion(widget.sesion ?? SesionActual()),
  );
  late final CuentaRepo _cuenta =
      widget.repositorioCuenta ?? CuentaRepoHttp(api: _api);
  late final DosPasosRepo _dosPasos =
      widget.repositorioDosPasos ?? DosPasosRepoHttp(api: _api);

  void _avisarPasswordCambiada() {
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(textoPasswordActualizada)));
  }

  @override
  Widget build(BuildContext context) {
    final movil = widget.movil;
    final separacion = movil ? AppTheme.espacioMd : AppTheme.espacioLg;
    return PaginaContenido(
      titulo: SeguridadView.titulo,
      descripcion: SeguridadView.descripcion,
      mostrarEncabezado: !movil,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TarjetaCuenta(
            movil: movil,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TituloTarjetaCuenta(
                  context.textos.comunContrasena,
                  movil: movil,
                ),
                const SizedBox(height: AppTheme.espacioSm),
                Text(
                  context.textos.cuentaContrasenaAyuda,
                  style: AppTheme.textoAyudaCampo,
                ),
                SizedBox(height: separacion),
                CambiarPasswordView(
                  repositorio: _cuenta,
                  movil: movil,
                  onCambiada: _avisarPasswordCambiada,
                ),
              ],
            ),
          ),
          SizedBox(height: separacion),
          TarjetaCuenta(
            movil: movil,
            child: SeccionDosPasos(
              repositorio: _dosPasos,
              estiloTitulo: movil
                  ? AppTheme.tituloSeccionMovil
                  : AppTheme.tituloSeccion,
            ),
          ),
        ],
      ),
    );
  }
}
