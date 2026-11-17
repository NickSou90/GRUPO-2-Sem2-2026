import 'package:flutter/material.dart';

import '../../data/services/estado_servidor.dart';
import '../estilos/app_theme.dart';
import 'banner_mensaje.dart';

/// Muestra sobre cualquier pantalla el aviso de que el servidor se está
/// despertando (ver [EstadoServidor]). Se monta una sola vez, en el
/// `builder` de `MaterialApp.router`.
class AvisoConexionServidor extends StatelessWidget {
  const AvisoConexionServidor({super.key, required this.child, this.estado});

  final Widget child;

  /// Por defecto, la instancia compartida que usan los `ApiClient`.
  final EstadoServidor? estado;

  static const texto =
      'Conectando con el servidor… La primera conexión puede tardar hasta 2 minutos.';

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        ValueListenableBuilder<bool>(
          valueListenable: (estado ?? EstadoServidor.instancia).conectando,
          builder: (context, conectando, _) {
            if (!conectando) return const SizedBox.shrink();
            return Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(AppTheme.espacioSm),
                  child: Semantics(
                    liveRegion: true,
                    child: const BannerMensaje(
                      tipo: TipoBanner.informacion,
                      texto: texto,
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
