import 'package:flutter/material.dart';

import '../../../estilos/app_theme.dart';
import '../../../../routing/navegacion_movil.dart';
import '../../../../routing/ruta_app.dart';

/// Destino de una pestaña de la barra inferior: etiqueta, ícono Material
/// y [RutaApp] al que navega con la FACHADA [irATabMovil] (la tab raíz
/// `RutaApp.paciente` resetea con `goNamed`; el resto apila sobre Inicio
/// con reset+push — ver la documentación de la fachada).
///
/// La barra es un widget puro (M2): la lista viene como parámetro para que
/// el shell y los planes siguientes decidan los destinos (la ruta de
/// Novedades del paciente todavía no existe en `RutaApp`).
class DestinoTabMovil {
  const DestinoTabMovil({
    required this.etiqueta,
    required this.icono,
    required this.ruta,
  });

  final String etiqueta;
  final IconData icono;
  final RutaApp ruta;
}

/// Barra de navegación inferior compartida del shell móvil (`.msmov-tabbar`,
/// F2): pega abajo, altura 64px, targets táctiles ≥48px, pestaña activa en
/// `primario` + bold e ícono ~1.25rem + etiqueta 0.72rem.
///
/// La pestaña activa se marca comparando cada destino con [destinoActual]
/// (el shell pasa `seccionActual.ruta` o la ruta en curso). Al tocar una
/// pestaña navega con la FACHADA [irATabMovil] (tab raíz = reset; el resto
/// apila sobre Inicio: back desde cualquier pestaña → Inicio); si se pasa
/// [onSeleccionar], delega en ese callback (útil para tests y para shells
/// que quieran interceptar la navegación).
class BarraNavegacionInferior extends StatelessWidget
    implements PreferredSizeWidget {
  const BarraNavegacionInferior({
    super.key,
    required this.destinos,
    required this.destinoActual,
    this.onSeleccionar,
  });

  final List<DestinoTabMovil> destinos;
  final RutaApp destinoActual;
  final ValueChanged<RutaApp>? onSeleccionar;

  @override
  Size get preferredSize => const Size.fromHeight(AppTheme.altoTabBar);

  @override
  Widget build(BuildContext context) {
    final paleta = AppTheme.paleta(context);
    return Material(
      color: paleta.superficie,
      // Column(min) da un ALTO determinado por su contenido (~64px + inset
      // inferior): como hijo DIRECTO del slot de la barra del Scaffold, una
      // Row con Expanded se medía SIN tope vertical y el
      // Container(alignment center) de cada pestaña se estiraba a toda la
      // pantalla — tapaba el body (height 0) y le robaba todos los taps.
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: paleta.borde)),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  for (final destino in destinos)
                    Expanded(
                      child: _PestanaTabbar(
                        destino: destino,
                        activa: destino.ruta == destinoActual,
                        onSeleccionar: onSeleccionar,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PestanaTabbar extends StatelessWidget {
  const _PestanaTabbar({
    required this.destino,
    required this.activa,
    required this.onSeleccionar,
  });

  final DestinoTabMovil destino;
  final bool activa;
  final ValueChanged<RutaApp>? onSeleccionar;

  @override
  Widget build(BuildContext context) {
    final paleta = AppTheme.paleta(context);
    void onTap() {
      final seleccionar = onSeleccionar;
      if (seleccionar != null) {
        seleccionar(destino.ruta);
      } else {
        // Fachada móvil (plan «botón atrás — Opción A», M5.4): la tab
        // raíz resetea con goNamed; el resto apila sobre Inicio con
        // reset+push — el back desde la pestaña SIEMPRE aterriza en
        // Inicio. La regla vive SOLO en la fachada.
        irATabMovil(context, destino.ruta);
      }
    }

    return Semantics(
      selected: activa,
      button: true,
      container: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(
              minHeight: AppTheme.altoTabBar,
              minWidth: AppTheme.altoTapMinimo,
            ),
            padding: const EdgeInsets.symmetric(
              vertical: AppTheme.espacioSm,
              horizontal: AppTheme.espacioXs,
            ),
            alignment: Alignment.center,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  destino.icono,
                  size: AppTheme.iconoTamanoTab,
                  color: activa ? paleta.primario : paleta.textoSecundario,
                ),
                const SizedBox(height: 3),
                Text(
                  destino.etiqueta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: activa
                      ? AppTheme.textoTabMovilActiva.copyWith(
                          color: paleta.primario,
                        )
                      : AppTheme.textoTabMovilInactiva.copyWith(
                          color: paleta.textoSecundario,
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
