import 'package:flutter/material.dart';

import '../estilos/app_theme.dart';
import '../../l10n/idioma_app.dart';

class PaginaContenido extends StatefulWidget {
  const PaginaContenido({
    super.key,
    required this.titulo,
    required this.child,
    this.descripcion,
    this.mostrarEncabezado = true,
    this.botonSubir = false,
  });

  final String titulo;
  final String? descripcion;
  final Widget child;
  final bool mostrarEncabezado;

  /// Muestra una flecha «Volver arriba» abajo a la derecha cuando la
  /// página se desplazó hacia abajo (para listados largos).
  final bool botonSubir;

  @override
  State<PaginaContenido> createState() => _PaginaContenidoState();
}

class _PaginaContenidoState extends State<PaginaContenido> {
  final _scroll = ScrollController();
  bool _mostrarSubir = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_alDesplazar);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _alDesplazar() {
    if (!widget.botonSubir) return;
    final mostrar = _scroll.offset > AppTheme.desplazamientoBotonSubir;
    if (mostrar != _mostrarSubir) setState(() => _mostrarSubir = mostrar);
  }

  void _subir() => _scroll.animateTo(
    0,
    duration: AppTheme.duracionVolverArriba,
    curve: Curves.easeOut,
  );

  @override
  Widget build(BuildContext context) {
    final pagina = Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppTheme.anchoContenido),
        child: SingleChildScrollView(
          primary: false,
          controller: _scroll,
          padding: const EdgeInsets.all(AppTheme.espacioLg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.mostrarEncabezado) ...[
                Text(
                  widget.titulo,
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                if (widget.descripcion != null) ...[
                  const SizedBox(height: AppTheme.espacioSm),
                  Text(widget.descripcion!),
                ],
                const SizedBox(height: AppTheme.espacioLg),
              ],
              widget.child,
            ],
          ),
        ),
      ),
    );
    if (!widget.botonSubir) return pagina;

    return Stack(
      children: [
        Positioned.fill(child: pagina),
        Positioned(
          right: AppTheme.espacioLg,
          bottom: AppTheme.espacioLg,
          child: IgnorePointer(
            ignoring: !_mostrarSubir,
            child: AnimatedOpacity(
              opacity: _mostrarSubir ? 1 : 0,
              duration: AppTheme.duracionVolverArriba,
              child: FloatingActionButton.small(
                key: const ValueKey('boton-volver-arriba'),
                heroTag: null,
                tooltip: context.textos.comunVolverArriba,
                onPressed: _subir,
                child: const Icon(Icons.arrow_upward),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class PaginaProvisional extends StatelessWidget {
  const PaginaProvisional({super.key, required this.titulo});

  final String titulo;

  @override
  Widget build(BuildContext context) => PaginaContenido(
    titulo: titulo,
    child: Text(textosActuales.comunPendienteImplementacion),
  );
}
