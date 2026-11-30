import 'package:flutter/material.dart';

import '../../data/services/estado_servidor.dart';
import '../estilos/app_theme.dart';
import 'banner_mensaje.dart';

/// Muestra sobre cualquier pantalla el aviso de que el servidor se está
/// despertando, o de que un pedido está tardando (ver [EstadoServidor]).
/// Se monta una sola vez, en el `builder` de `MaterialApp.router`.
class AvisoConexionServidor extends StatelessWidget {
  const AvisoConexionServidor({super.key, required this.child, this.estado});

  final Widget child;

  /// Por defecto, la instancia compartida que usan los `ApiClient`.
  final EstadoServidor? estado;

  static const texto =
      'Conectando con el servidor… La primera conexión puede tardar hasta 2 minutos.';

  static const textoCargando = 'Cargando… Puede tardar unos segundos.';

  @override
  Widget build(BuildContext context) {
    final servidor = estado ?? EstadoServidor.instancia;
    return Stack(
      children: [
        child,
        ListenableBuilder(
          listenable: Listenable.merge([
            servidor.conectando,
            servidor.cargando,
          ]),
          builder: (context, _) {
            final String? mensaje = servidor.conectando.value
                ? texto
                : (servidor.cargando.value ? textoCargando : null);
            if (mensaje == null) return const SizedBox.shrink();
            return Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(AppTheme.espacioSm),
                  child: Semantics(
                    liveRegion: true,
                    child: BannerMensaje(
                      tipo: TipoBanner.informacion,
                      texto: mensaje,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
