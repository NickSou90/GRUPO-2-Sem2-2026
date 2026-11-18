import 'package:flutter/material.dart';

import '../../../../data/repositories/cuenta_repo.dart';
import '../../../../data/repositories/cuenta_repo_http.dart';
import '../../../../data/services/api_client.dart';
import '../../../../data/services/sesion_actual.dart';
import '../../../compartidas/perfil/cambiar_password_view.dart';
import '../../../componentes/avatar_usuario.dart';
import '../../../componentes/panel/barra_panel.dart';
import '../../../estilos/app_theme.dart';
import '../perfil/perfil_movil_view.dart' show mostrarCambiarPasswordMovil;

/// Opciones del menú de la cuenta en la cabecera móvil.
enum OpcionCuentaMovil { verPerfil, cambiarPassword, cerrarSesion }

/// Avatar de la cabecera móvil que abre el menú de la cuenta, igual que el
/// de la barra web ([BarraPanel]): «Mi perfil», «Cambiar contraseña» y
/// «Cerrar sesión». «Cambiar contraseña» abre la hoja inferior móvil del
/// formulario de RF-03.
class MenuCuentaMovil extends StatelessWidget {
  const MenuCuentaMovil({
    super.key,
    required this.sesion,
    this.onVerPerfil,
    this.onCerrarSesion,
    this.repositorioCuenta,
  });

  static const claveBoton = Key('avatar-cabecera-movil');
  static const claveVerPerfil = Key('menu-cuenta-movil-perfil');
  static const claveCambiarPassword = Key('menu-cuenta-movil-password');
  static const claveCerrarSesion = Key('menu-cuenta-movil-cerrar-sesion');

  final SesionActual? sesion;
  final VoidCallback? onVerPerfil;
  final VoidCallback? onCerrarSesion;

  /// Para tests; si no, «Cambiar contraseña» usa el repo HTTP con el JWT de
  /// [sesion].
  final CuentaRepo? repositorioCuenta;

  Future<void> _cambiarPassword(BuildContext context) async {
    final repositorio =
        repositorioCuenta ??
        CuentaRepoHttp(
          api: ApiClient(
            tokenProvider: TokenProviderSesion(sesion ?? SesionActual()),
          ),
        );
    final cambiada = await mostrarCambiarPasswordMovil(
      context,
      repositorio: repositorio,
    );
    if (!cambiada || !context.mounted) return;
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(const SnackBar(content: Text(textoPasswordActualizada)));
  }

  void _seleccionar(BuildContext context, OpcionCuentaMovil opcion) {
    switch (opcion) {
      case OpcionCuentaMovil.verPerfil:
        onVerPerfil?.call();
      case OpcionCuentaMovil.cambiarPassword:
        _cambiarPassword(context);
      case OpcionCuentaMovil.cerrarSesion:
        onCerrarSesion?.call();
    }
  }

  PopupMenuItem<OpcionCuentaMovil> _opcion(
    OpcionCuentaMovil valor,
    Key clave,
    IconData icono,
    String texto,
  ) => PopupMenuItem<OpcionCuentaMovil>(
    key: clave,
    value: valor,
    child: Row(
      children: [
        Icon(icono, size: 20),
        const SizedBox(width: AppTheme.espacioSm),
        // Flexible: con texto grande no desborda el ancho máximo del menú.
        Flexible(
          child: Text(texto, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<OpcionCuentaMovil>(
      key: claveBoton,
      tooltip: 'Abrir menú de la cuenta',
      position: PopupMenuPosition.under,
      padding: EdgeInsets.zero,
      onSelected: (opcion) => _seleccionar(context, opcion),
      itemBuilder: (context) => [
        _opcion(
          OpcionCuentaMovil.verPerfil,
          claveVerPerfil,
          Icons.account_circle_outlined,
          BarraPanel.textoMiPerfil,
        ),
        _opcion(
          OpcionCuentaMovil.cambiarPassword,
          claveCambiarPassword,
          Icons.lock_reset,
          BarraPanel.textoCambiarPassword,
        ),
        _opcion(
          OpcionCuentaMovil.cerrarSesion,
          claveCerrarSesion,
          Icons.logout,
          BarraPanel.textoCerrarSesion,
        ),
      ],
      child: AvatarUsuario(sesion: sesion),
    );
  }
}
