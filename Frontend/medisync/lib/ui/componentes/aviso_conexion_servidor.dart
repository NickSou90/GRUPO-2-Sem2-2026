import 'package:flutter/material.dart';

import '../../data/services/estado_servidor.dart';
import '../estilos/app_theme.dart';
import '../../l10n/idioma_app.dart';

/// Muestra sobre cualquier pantalla el aviso de que el servidor se está
/// despertando, o de que un pedido está tardando (ver [EstadoServidor]).
/// Se monta una sola vez, en el `builder` de `MaterialApp.router`.
///
/// Es un recuadro chico abajo a la izquierda (los botones flotantes de la app
/// van abajo a la derecha) que no recibe toques, para no tapar el menú ni las
/// acciones de la pantalla mientras está visible.
class AvisoConexionServidor extends StatelessWidget {
  const AvisoConexionServidor({super.key, required this.child, this.estado});

  final Widget child;

  /// Por defecto, la instancia compartida que usan los `ApiClient`.
  final EstadoServidor? estado;

  static String get texto => textosActuales.servidorConectando;

  static String get textoCargando => textosActuales.servidorCargando;

  /// Ancho máximo del recuadro; el texto largo de "Conectando" pasa a dos
  /// líneas en lugar de ocupar todo el ancho.
  static const anchoMaximo = 420.0;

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
              left: 0,
              bottom: 0,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(AppTheme.espacioMd),
                  child: IgnorePointer(
                    child: Semantics(
                      liveRegion: true,
                      child: _RecuadroAviso(texto: mensaje),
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

/// Recuadro compacto con un indicador de progreso y el texto del aviso.
class _RecuadroAviso extends StatelessWidget {
  const _RecuadroAviso({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final frente = esquema.onSecondaryContainer;
    return ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: AvisoConexionServidor.anchoMaximo,
      ),
      child: Material(
        color: esquema.secondaryContainer,
        elevation: 6,
        borderRadius: BorderRadius.circular(AppTheme.radioCampo),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.espacioMd + 4,
            vertical: AppTheme.espacioSm + 6,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: frente,
                ),
              ),
              const SizedBox(width: AppTheme.espacioSm + 4),
              Flexible(
                child: Text(
                  texto,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: frente, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
