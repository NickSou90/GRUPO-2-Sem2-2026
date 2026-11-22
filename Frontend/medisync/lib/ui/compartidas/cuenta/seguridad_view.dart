import 'package:flutter/material.dart';

import '../../../data/repositories/cuenta_repo.dart';
import '../../../data/repositories/cuenta_repo_http.dart';
import '../../../data/repositories/dos_pasos_repo.dart';
import '../../../data/services/api_client.dart';
import '../../../data/services/sesion_actual.dart';
import '../../componentes/campo_clave.dart';
import '../../componentes/pagina_contenido.dart';
import '../../estilos/app_theme.dart';
import '../../paciente/movil/perfil/perfil_movil_view.dart'
    show mostrarCambiarPasswordMovil;
import '../perfil/cambiar_password_view.dart';
import '../perfil/componentes/seccion_dos_pasos.dart';
import 'tarjeta_cuenta.dart';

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

  static const titulo = 'Seguridad';
  static const descripcion =
      'Administre su contraseña y la verificación en dos pasos.';
  static const claveCambiarPassword = Key('boton-cambiar-password');

  final SesionActual? sesion;
  final CuentaRepo? repositorioCuenta;
  final DosPasosRepo? repositorioDosPasos;

  /// En móvil el título vive en la cabecera del shell, las tarjetas usan el
  /// estilo móvil y el formulario de contraseña abre en una hoja inferior.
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

  Future<void> _cambiarPassword() async {
    final cambiada = widget.movil
        ? await mostrarCambiarPasswordMovil(context, repositorio: _cuenta)
        : await mostrarCambiarPassword(context, repositorio: _cuenta);
    if (!cambiada || !mounted) return;
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(const SnackBar(content: Text(textoPasswordActualizada)));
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
                TituloTarjetaCuenta('Contraseña', movil: movil),
                const SizedBox(height: AppTheme.espacioSm),
                const Text(
                  'Use una contraseña que no use en otros sitios y no la '
                  'comparta con nadie.',
                  style: AppTheme.textoAyudaCampo,
                ),
                const SizedBox(height: AppTheme.espacioMd),
                Align(
                  alignment: movil
                      ? AlignmentDirectional.center
                      : AlignmentDirectional.centerStart,
                  child: SizedBox(
                    width: movil ? double.infinity : null,
                    child: BotonSecundario(
                      key: SeguridadView.claveCambiarPassword,
                      texto: 'Cambiar contraseña',
                      icono: Icons.lock_reset,
                      onPressed: _cambiarPassword,
                    ),
                  ),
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
