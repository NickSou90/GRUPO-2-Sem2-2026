import 'package:flutter/material.dart';

import '../../../../data/services/sesion_actual.dart';
import '../../../compartidas/cuenta/seccion_cuenta.dart';
import '../../../componentes/avatar_usuario.dart';
import '../../../componentes/confirmar_cierre_sesion.dart';
import '../../../componentes/panel/barra_panel.dart';
import '../../../estilos/app_theme.dart';
import '../../../estilos/tema_inicio.dart';
import '../../../../l10n/idioma_app.dart';

/// Avatar de la cabecera móvil que abre el menú de la cuenta, igual que el
/// de la barra web ([BarraPanel]): «Mi perfil», «Preferencias», «Seguridad»,
/// el tema y «Cerrar sesión». Las tres primeras abren su pantalla
/// ([onAbrirCuenta]); el cambio de contraseña vive en «Seguridad».
/// «Cerrar sesión» pide confirmación antes ([ConfirmarCierreSesion]).
class MenuCuentaMovil extends StatelessWidget {
  const MenuCuentaMovil({
    super.key,
    required this.sesion,
    this.onAbrirCuenta,
    this.onCerrarSesion,
  });

  static const claveBoton = Key('avatar-cabecera-movil');
  static const claveCerrarSesion = Key('menu-cuenta-movil-cerrar-sesion');

  final SesionActual? sesion;
  final ValueChanged<SeccionCuenta>? onAbrirCuenta;
  final VoidCallback? onCerrarSesion;

  /// Fila de una opción: ícono y texto.
  Widget _fila(IconData icono, String texto) => Row(
    children: [
      Icon(icono, size: 20),
      const SizedBox(width: AppTheme.espacioSm),
      // Flexible: con texto grande no desborda el ancho máximo del menú.
      Flexible(
        child: Text(texto, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final tema = TemaInicioScope.maybeOf(context);
    return PopupMenuButton<SeccionCuenta>(
      key: claveBoton,
      tooltip: textosActuales.cuentaAbrirMenu,
      position: PopupMenuPosition.under,
      padding: EdgeInsets.zero,
      onSelected: (seccion) => onAbrirCuenta?.call(seccion),
      itemBuilder: (context) => [
        for (final seccion in SeccionCuenta.values)
          PopupMenuItem<SeccionCuenta>(
            key: seccion.clave,
            value: seccion,
            child: _fila(seccion.icono, seccion.texto),
          ),
        if (tema != null)
          PopupMenuItem<SeccionCuenta>(
            onTap: tema.alternar,
            child: _fila(
              tema.oscuro
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
              tema.oscuro ? textosActuales.temaModoClaro : textosActuales.temaModoOscuro,
            ),
          ),
        // Sin valor: no abre ninguna pantalla de la cuenta.
        PopupMenuItem<SeccionCuenta>(
          key: claveCerrarSesion,
          onTap: onCerrarSesion == null
              ? null
              : () => ConfirmarCierreSesion.preguntar(context, onCerrarSesion),
          child: _fila(Icons.logout, BarraPanel.textoCerrarSesion),
        ),
      ],
      child: AvatarUsuario(sesion: sesion),
    );
  }
}
