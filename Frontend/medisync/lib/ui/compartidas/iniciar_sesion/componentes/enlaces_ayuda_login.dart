import 'package:flutter/material.dart';

import '../../../estilos/app_theme.dart';
import '../textos_iniciar_sesion.dart';

/// Bloque inferior del mock-up: «¿Olvidaste tu contraseña?» (derecha, sobre
/// el botón) y pie «¿Todavía no tienes cuenta? Registrate» (centrado).
///
/// Los dos enlaces se subrayan y muestran la manito al pasar el mouse.
class EnlacesAyudaLogin extends StatelessWidget {
  const EnlacesAyudaLogin({
    super.key,
    this.onOlvidePassword,
    this.onRegistrarse,
    this.centrado = false,
    this.colorEnlaces,
    this.colorTexto,
  });

  /// Tarjeta embebida de la pantalla pública: «¿Olvidaste tu contraseña?»
  /// va centrado (debajo del botón) y más pegado al pie de registro.
  final bool centrado;

  final VoidCallback? onOlvidePassword;
  final VoidCallback? onRegistrarse;

  /// Color de los enlaces; por defecto, el acento del tema.
  final Color? colorEnlaces;

  /// Color de «¿Todavía no tienes cuenta?»; por defecto, texto secundario.
  final Color? colorTexto;

  @override
  Widget build(BuildContext context) {
    final acento = colorEnlaces ?? Theme.of(context).colorScheme.primary;
    final estiloPie = colorTexto == null
        ? AppTheme.textoPieRegistro
        : AppTheme.textoPieRegistro.copyWith(color: colorTexto);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          // Mismo alto táctil que tenía como botón.
          constraints: const BoxConstraints(minHeight: AppTheme.altoTapMinimo),
          child: Align(
            alignment: centrado ? Alignment.center : Alignment.centerRight,
            child: _Enlace(
              texto: TextosIniciarSesion.olvidePassword,
              estilo: AppTheme.textoPieRegistro.copyWith(
                fontWeight: FontWeight.w500,
              ),
              color: acento,
              onTap: onOlvidePassword,
            ),
          ),
        ),
        SizedBox(height: centrado ? AppTheme.espacioXs : AppTheme.espacioLg),
        Text.rich(
          TextSpan(
            style: estiloPie,
            children: [
              TextSpan(text: '${TextosIniciarSesion.pieRegistro} '),
              // Alineado por la línea base del texto: así «Registrate» queda
              // a la misma altura que la frase y no parece flotar.
              WidgetSpan(
                alignment: PlaceholderAlignment.baseline,
                baseline: TextBaseline.alphabetic,
                child: _Enlace(
                  texto: TextosIniciarSesion.accionRegistro,
                  estilo: AppTheme.textoPieRegistro.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  color: acento,
                  onTap: onRegistrarse,
                ),
              ),
            ],
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

/// Enlace de texto: al pasar el mouse cambia el cursor a la manito y se
/// subraya, para que se note que se puede pulsar.
class _Enlace extends StatefulWidget {
  const _Enlace({
    required this.texto,
    required this.estilo,
    required this.color,
    this.onTap,
  });

  final String texto;
  final TextStyle estilo;
  final Color color;
  final VoidCallback? onTap;

  @override
  State<_Enlace> createState() => _EnlaceState();
}

class _EnlaceState extends State<_Enlace> {
  bool _encima = false;

  void _marcar(bool encima) {
    if (_encima != encima) setState(() => _encima = encima);
  }

  @override
  Widget build(BuildContext context) {
    final activo = widget.onTap != null;
    final subrayado = activo && _encima;
    return Semantics(
      link: true,
      child: MouseRegion(
        cursor: activo ? SystemMouseCursors.click : MouseCursor.defer,
        onEnter: (_) => _marcar(true),
        onExit: (_) => _marcar(false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: Text(
            widget.texto,
            style: widget.estilo.copyWith(
              color: widget.color,
              decoration: subrayado
                  ? TextDecoration.underline
                  : TextDecoration.none,
              decorationColor: widget.color,
            ),
          ),
        ),
      ),
    );
  }
}
