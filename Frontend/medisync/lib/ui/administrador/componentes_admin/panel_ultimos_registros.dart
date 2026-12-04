import 'package:flutter/material.dart';

import '../../estilos/app_theme.dart';
import '../../../l10n/idioma_app.dart';

/// Un registro del panel: título, detalle opcional y etiqueta opcional
/// (p. ej. «Activo», «Médico»).
typedef ItemUltimoRegistro = ({
  String titulo,
  String? detalle,
  String? etiqueta,
});

/// Pone el formulario de alta y el panel de últimos registros lado a lado;
/// si no entran, el panel va debajo del formulario.
class DisposicionAlta extends StatelessWidget {
  const DisposicionAlta({
    super.key,
    required this.formulario,
    required this.panel,
  });

  final Widget formulario;
  final Widget panel;

  static const _anchoDosColumnas =
      AppTheme.anchoTarjetaModal +
      AppTheme.espacioLg +
      AppTheme.anchoPanelUltimosRegistros;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= _anchoDosColumnas) {
          return Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Flexible(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppTheme.anchoTarjetaModal,
                    ),
                    child: formulario,
                  ),
                ),
                const SizedBox(width: AppTheme.espacioLg),
                SizedBox(
                  width: AppTheme.anchoPanelUltimosRegistros,
                  child: panel,
                ),
              ],
            ),
          );
        }
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppTheme.anchoTarjetaModal,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                formulario,
                const SizedBox(height: AppTheme.espacioLg),
                panel,
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Panel de solo lectura con los últimos registros dados de alta (sin
/// editar ni borrar) y el enlace «Ver listado completo →».
///
/// [cargar] devuelve los registros del más nuevo al más viejo; el panel
/// muestra los primeros [AppTheme.cantidadUltimosRegistros]. Cada vez que
/// cambia [version] (p. ej. tras un alta exitosa) vuelve a cargar.
class PanelUltimosRegistros extends StatefulWidget {
  const PanelUltimosRegistros({
    super.key,
    required this.titulo,
    required this.cargar,
    required this.textoVacio,
    this.onVerListado,
    this.version = 0,
  });

  static String get textoVerListado => textosActuales.admVerListadoCompleto;
  static String get textoCargando => textosActuales.admCargandoPuntos;
  static String get textoError => textosActuales.admErrorUltimos;

  final String titulo;
  final Future<List<ItemUltimoRegistro>> Function() cargar;
  final String textoVacio;
  final VoidCallback? onVerListado;
  final int version;

  @override
  State<PanelUltimosRegistros> createState() => _PanelUltimosRegistrosState();
}

class _PanelUltimosRegistrosState extends State<PanelUltimosRegistros> {
  List<ItemUltimoRegistro>? _items;
  bool _error = false;
  int _pedido = 0;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void didUpdateWidget(covariant PanelUltimosRegistros anterior) {
    super.didUpdateWidget(anterior);
    if (anterior.version != widget.version) _cargar();
  }

  Future<void> _cargar() async {
    // Solo cuenta la última carga pedida (las anteriores se descartan).
    final pedido = ++_pedido;
    try {
      final items = await widget.cargar();
      if (!mounted || pedido != _pedido) return;
      setState(() {
        _items = items.take(AppTheme.cantidadUltimosRegistros).toList();
        _error = false;
      });
    } catch (_) {
      if (!mounted || pedido != _pedido) return;
      setState(() => _error = true);
    }
  }

  Widget _mensaje(String texto) => Padding(
    padding: const EdgeInsets.all(AppTheme.espacioMd),
    child: Text(texto, style: AppTheme.textoAyudaCampo),
  );

  @override
  Widget build(BuildContext context) {
    final items = _items;
    final Widget contenido;
    if (_error && items == null) {
      contenido = _mensaje(PanelUltimosRegistros.textoError);
    } else if (items == null) {
      contenido = _mensaje(PanelUltimosRegistros.textoCargando);
    } else if (items.isEmpty) {
      contenido = _mensaje(widget.textoVacio);
    } else {
      contenido = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0)  Divider(height: 1, color: AppTheme.paleta(context).borde),
            _FilaRegistro(item: items[i]),
          ],
        ],
      );
    }

    return Container(
      key: const ValueKey('panel-ultimos-registros'),
      decoration: BoxDecoration(
        color: AppTheme.paleta(context).superficie,
        borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
        border: Border.all(color: AppTheme.paleta(context).borde),
        boxShadow: AppTheme.sombraTarjeta,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.espacioMd,
              AppTheme.espacioMd,
              AppTheme.espacioMd,
              AppTheme.espacioSm + AppTheme.espacioXs,
            ),
            child: Text(
              widget.titulo,
              style: AppTheme.estiloConPaleta(
                context,
                AppTheme.tituloPanelUltimosRegistros,
              ),
            ),
          ),
           Divider(height: 1, color: AppTheme.paleta(context).borde),
          contenido,
           Divider(height: 1, color: AppTheme.paleta(context).borde),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              key: const ValueKey('panel-ultimos-ver-listado'),
              onPressed: widget.onVerListado,
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.paleta(context).texto,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.espacioMd,
                  vertical: AppTheme.espacioSm + AppTheme.espacioXs,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      PanelUltimosRegistros.textoVerListado,
                      style: AppTheme.estiloConPaleta(
                        context,
                        AppTheme.enlacePanelUltimosRegistros,
                      ),
                    ),
                  ),
                  SizedBox(width: AppTheme.espacioXs),
                  Icon(Icons.arrow_forward, size: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilaRegistro extends StatelessWidget {
  const _FilaRegistro({required this.item});

  final ItemUltimoRegistro item;

  @override
  Widget build(BuildContext context) {
    final detalle = item.detalle;
    final etiqueta = item.etiqueta;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.espacioMd,
        vertical: AppTheme.espacioSm + AppTheme.espacioXs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.titulo,
            style: AppTheme.estiloConPaleta(
              context,
              AppTheme.textoItemUltimoRegistro,
            ),
          ),
          if (detalle != null && detalle.isNotEmpty) ...[
            const SizedBox(height: AppTheme.espacioXs / 2),
            Text(detalle, style: AppTheme.textoAyudaCampo),
          ],
          if (etiqueta != null && etiqueta.isNotEmpty) ...[
            const SizedBox(height: AppTheme.espacioXs),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.espacioSm,
                vertical: AppTheme.espacioXs / 2,
              ),
              decoration: BoxDecoration(
                color: AppTheme.paleta(context).acentoPublicoSuave,
                borderRadius: BorderRadius.circular(AppTheme.radioCampo),
              ),
              child: Text(
                etiqueta,
                style: AppTheme.estiloConPaleta(
                  context,
                  AppTheme.etiquetaUltimoRegistro,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// «Consultorio 104 - Piso 1»; el piso 0 se muestra como «Planta Baja».
String tituloConsultorio(int numero, int piso) =>
    textosActuales.admTituloConsultorio(
      numero,
      piso == 0 ? textosActuales.admPlantaBaja : textosActuales.funPiso(piso),
    );

/// «ACTIVO» → «Activo» (estado de un usuario tal como lo manda el backend).
String? estadoLegible(String? estado) {
  final limpio = estado?.trim() ?? '';
  if (limpio.isEmpty) return null;
  final minuscula = limpio.toLowerCase().replaceAll('_', ' ');
  return minuscula[0].toUpperCase() + minuscula.substring(1);
}
