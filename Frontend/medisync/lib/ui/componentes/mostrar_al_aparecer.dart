import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Duración del desplazamiento automático hasta una parte de la pantalla.
const duracionDesplazamiento = Duration(milliseconds: 350);

/// Desplaza la pantalla hasta [contexto] si no se ve entero: lo centra si
/// entra en la pantalla y, si es más alto, deja su borde superior arriba.
/// No hace nada si ya se ve completo o si no está dentro de algo desplazable.
Future<void> mostrarEnPantalla(BuildContext contexto) async {
  if (!contexto.mounted) return;
  final objeto = contexto.findRenderObject();
  final desplazable = Scrollable.maybeOf(contexto);
  if (objeto == null || !objeto.attached || desplazable == null) return;
  final viewport = RenderAbstractViewport.maybeOf(objeto);
  if (viewport == null) return;

  final posicion = desplazable.position;
  // Desplazamiento que deja el borde superior arriba / el inferior abajo.
  final conTopeArriba = viewport.getOffsetToReveal(objeto, 0).offset;
  final conPieAbajo = viewport.getOffsetToReveal(objeto, 1).offset;
  final entra = conPieAbajo <= conTopeArriba;
  if (entra &&
      posicion.pixels >= conPieAbajo - 0.5 &&
      posicion.pixels <= conTopeArriba + 0.5) {
    return; // ya se ve entero
  }

  final sinAnimaciones = MediaQuery.maybeDisableAnimationsOf(contexto) ?? false;
  await Scrollable.ensureVisible(
    contexto,
    alignment: entra ? 0.5 : 0,
    duration: sinAnimaciones ? Duration.zero : duracionDesplazamiento,
    curve: Curves.easeInOut,
  );
}

/// Envuelve una parte de la pantalla que aparece por una acción del usuario
/// (p. ej. los médicos al elegir la especialidad): cuando aparece, y cada vez
/// que cambia [clave], la pantalla se desplaza hasta mostrarla
/// ([mostrarEnPantalla]), así no hace falta buscarla.
class MostrarAlAparecer extends StatefulWidget {
  const MostrarAlAparecer({
    super.key,
    required this.child,
    this.clave,
    this.alAparecer = true,
    this.activo = true,
  });

  final Widget child;

  /// Cuando cambia, se vuelve a desplazar (p. ej. el día elegido).
  final Object? clave;

  /// false → no se desplaza al construirse por primera vez, solo cuando
  /// cambia [clave] (para lo que ya está visible al entrar a la pantalla).
  final bool alAparecer;

  /// false → nunca desplaza (p. ej. sin nada elegido todavía).
  final bool activo;

  @override
  State<MostrarAlAparecer> createState() => _MostrarAlAparecerState();
}

class _MostrarAlAparecerState extends State<MostrarAlAparecer> {
  @override
  void initState() {
    super.initState();
    if (widget.alAparecer) _programar();
  }

  @override
  void didUpdateWidget(MostrarAlAparecer anterior) {
    super.didUpdateWidget(anterior);
    if (widget.clave != anterior.clave) _programar();
  }

  /// Después del frame: recién ahí la parte nueva tiene tamaño y posición.
  void _programar() {
    if (!widget.activo) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.activo) unawaited(mostrarEnPantalla(context));
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
