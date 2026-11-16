import 'package:flutter/material.dart';

import '../../../data/services/sesion_actual.dart';
import '../../estilos/app_theme.dart';
import '../acciones_usuario.dart';
import '../avatar_usuario.dart';
import '../barra_navegacion.dart';

/// Barra superior de los paneles por rol (administrador, funcionario).
///
/// Arriba, centrado, el [rotulo] (p. ej. «Administrador - MediSync»). Debajo,
/// el logo a la izquierda (centrado en el alto completo de la barra), la
/// navegación centrada y la cuenta («nombre ▾», con «Mi perfil» y «Cerrar
/// sesión») a la derecha. Unas ondas celestes tenues decoran el fondo.
///
/// Cada rol arma su navegación: [opcionesExtendidas] cuando entra completa
/// (necesita [anchoOpcionesExtendidas]) y [opcionesCompactas] (el menú
/// hamburguesa) cuando no.
class BarraPanel extends StatelessWidget implements PreferredSizeWidget {
  const BarraPanel({
    super.key,
    required this.rotulo,
    required this.nombreUsuario,
    required this.opcionesExtendidas,
    required this.anchoOpcionesExtendidas,
    required this.opcionesCompactas,
    this.onVerPerfil,
    this.onCerrarSesion,
    this.sesion,
  });

  static const textoMiPerfil = 'Mi perfil';
  static const textoCerrarSesion = 'Cerrar sesión';
  static const claveCuenta = ValueKey('panel-menu-cuenta');

  /// Ancho que necesitan las opciones con [textos], medido con el estilo de
  /// la opción activa (el más ancho) y el padding de [estiloOpcion].
  static double anchoOpciones(BuildContext context, Iterable<String> textos) {
    var ancho = BarraNavegacion.holgura;
    for (final texto in textos) {
      final pintor = TextPainter(
        text: TextSpan(
          text: texto,
          style: AppTheme.textoNavegacionPublicaActiva,
        ),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      final boton = pintor.width + BarraNavegacion.paddingBoton * 2;
      pintor.dispose();
      ancho += boton < 48 ? 48 : boton;
    }
    return ancho;
  }

  /// Estilo de un botón de navegación (texto oscuro; el activo en azul
  /// sobre fondo celeste).
  static ButtonStyle estiloOpcion(bool seleccionada) {
    return TextButton.styleFrom(
      minimumSize: const Size(48, 44),
      foregroundColor: seleccionada ? AppTheme.primario : AppTheme.texto,
      backgroundColor: seleccionada ? AppTheme.primarioSuave : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radio),
      ),
      textStyle: seleccionada
          ? AppTheme.textoNavegacionPublicaActiva
          : AppTheme.textoNavegacionAdmin,
    );
  }

  final String rotulo;

  /// Nombre de la cuenta cuando no hay sesión (con sesión se muestra el de
  /// la sesión, ver [_nombre]).
  final String nombreUsuario;
  final Widget opcionesExtendidas;
  final double anchoOpcionesExtendidas;
  final Widget opcionesCompactas;
  final VoidCallback? onVerPerfil;
  final VoidCallback? onCerrarSesion;

  /// Sesión del usuario: con ella el avatar de la cuenta muestra su foto de
  /// perfil (o sus iniciales); sin sesión (tests), el ícono de persona.
  final SesionActual? sesion;

  /// Nombre que muestra la cuenta: el de la sesión iniciada o, sin ella,
  /// [nombreUsuario].
  String get _nombre => nombreParaBarra(sesion, nombreUsuario);

  /// Avatar, separaciones y flecha de la cuenta (sin el nombre).
  static const _anchoCuentaSinNombre =
      AppTheme.ladoIconoIndicadorAdmin + AppTheme.espacioSm * 3 + 20;

  @override
  Size get preferredSize => const Size.fromHeight(AppTheme.altoBarraAdmin);

  Widget _cuenta(double anchoMaximoNombre) => _CuentaPanel(
    onVerPerfil: onVerPerfil,
    onCerrarSesion: onCerrarSesion,
    bloque: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.espacioXs,
        vertical: AppTheme.espacioXs,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Foto de perfil de la sesión (o sus iniciales; sin
          // sesión, el ícono de persona), con el borde de la barra.
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppTheme.bordeBotonSecundario),
            ),
            child: AvatarUsuario(
              sesion: sesion,
              radio: AppTheme.ladoIconoIndicadorAdmin / 2,
            ),
          ),
          const SizedBox(width: AppTheme.espacioSm),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: anchoMaximoNombre),
            child: Text(
              _nombre,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.textoNavegacionAdmin,
            ),
          ),
          const Icon(
            Icons.keyboard_arrow_down,
            size: 20,
            color: AppTheme.texto,
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.superficie,
      child: SafeArea(
        bottom: false,
        child: Container(
          height: AppTheme.altoBarraAdmin,
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppTheme.borde)),
          ),
          child: CustomPaint(
            painter: const _OndasBarraPanel(),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final angosta = constraints.maxWidth < AppTheme.anchoMovil;
                final margen = angosta
                    ? AppTheme.espacioSm
                    : AppTheme.espacioLg;
                final anchoLogo = angosta
                    ? AppTheme.anchoLogoBarraAdminCompacta
                    : AppTheme.anchoLogoBarraAdmin;
                final anchoMaximoNombre = angosta ? 72.0 : 180.0;
                final anchoNombre = BarraNavegacion.anchoTexto(
                  context,
                  _nombre,
                );
                final anchoCuenta =
                    _anchoCuentaSinNombre +
                    (anchoNombre < anchoMaximoNombre
                        ? anchoNombre
                        : anchoMaximoNombre);
                final requerido =
                    margen * 2 +
                    anchoLogo * 2 +
                    anchoOpcionesExtendidas +
                    (anchoCuenta > anchoLogo ? anchoCuenta - anchoLogo : 0);
                final extendida = requerido <= constraints.maxWidth;

                final barra = Column(
                  children: [
                    SizedBox(
                      height: AppTheme.altoRotuloBarraAdmin,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.only(
                            top: AppTheme.espacioXs,
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              rotulo,
                              maxLines: 1,
                              style: AppTheme.rotuloBarraAdmin,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: margen),
                        child: Row(
                          children: [
                            // Lugar del logo: se dibuja aparte (ver abajo)
                            // para centrarlo en el alto completo de la barra.
                            SizedBox(width: anchoLogo),
                            Expanded(
                              child: extendida
                                  // Red de seguridad: si la medición queda
                                  // corta, se achica en vez de desbordar.
                                  ? Center(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: opcionesExtendidas,
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                            if (!extendida) opcionesCompactas,
                            // La cuenta ocupa al menos lo mismo que el logo:
                            // así la navegación queda centrada en la barra.
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                minWidth: extendida ? anchoLogo : 0,
                              ),
                              child: Align(
                                widthFactor: 1,
                                alignment: Alignment.centerRight,
                                child: _cuenta(anchoMaximoNombre),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );

                return Stack(
                  children: [
                    barra,
                    // Logo centrado en el alto completo de la barra (rótulo
                    // incluido), dentro de su lugar a la izquierda.
                    Positioned(
                      left: margen,
                      top: 0,
                      bottom: 0,
                      width: anchoLogo,
                      child: Center(
                        child: Image.asset(
                          BarraNavegacion.rutaLogo,
                          key: const ValueKey('medisync-logo'),
                          height:
                              AppTheme.altoBarraAdmin - AppTheme.espacioSm * 2,
                          fit: BoxFit.contain,
                          semanticLabel: 'MediSync',
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Cuenta de la barra: [bloque] (foto + nombre ▾) que abre el menú con
/// «Mi perfil» y «Cerrar sesión». El menú queda alineado con el bloque:
/// mismos bordes y mismo ancho. Si el bloque es más angosto que las
/// opciones (pantallas chicas), el menú crece hacia la izquierda y
/// conserva el borde derecho del bloque.
class _CuentaPanel extends StatefulWidget {
  const _CuentaPanel({
    required this.bloque,
    required this.onVerPerfil,
    required this.onCerrarSesion,
  });

  final Widget bloque;
  final VoidCallback? onVerPerfil;
  final VoidCallback? onCerrarSesion;

  @override
  State<_CuentaPanel> createState() => _CuentaPanelState();
}

class _CuentaPanelState extends State<_CuentaPanel> {
  final _claveBloque = GlobalKey();
  final _claveOpcion = GlobalKey();
  double _anchoBloque = 0;

  /// Corrimiento a la izquierda del menú cuando es más ancho que el bloque:
  /// así su borde derecho coincide con el del bloque.
  double _corrimiento = 0;

  void _alternar(MenuController controlador) {
    if (controlador.isOpen) {
      controlador.close();
      return;
    }
    final ancho = _anchoEnOverlay(_claveBloque);
    if (ancho != _anchoBloque) setState(() => _anchoBloque = ancho);
    controlador.open();
    // El ancho natural del menú se conoce recién dibujado: si supera al
    // bloque, se corre para alinear los bordes derechos.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final anchoMenu = _anchoEnOverlay(_claveOpcion);
      final sobrante = anchoMenu - _anchoBloque;
      final corrimiento = sobrante > 0.5 ? -sobrante : 0.0;
      if (corrimiento != _corrimiento) {
        setState(() => _corrimiento = corrimiento);
      }
    });
  }

  /// Ancho de lo que identifica [clave], medido en el overlay donde se
  /// dibuja el menú. El panel está ampliado ([EscalaPanel]) pero ese overlay
  /// puede no estarlo (con go_router es el del navegador raíz): el ancho
  /// local no alcanza, hay que llevarlo a las coordenadas del overlay.
  double _anchoEnOverlay(GlobalKey clave) {
    final caja = clave.currentContext?.findRenderObject();
    final overlay = Overlay.maybeOf(context)?.context.findRenderObject();
    if (caja is! RenderBox || !caja.hasSize) return 0;
    if (overlay is! RenderBox) return caja.size.width;
    final izquierda = caja.localToGlobal(Offset.zero, ancestor: overlay);
    final derecha = caja.localToGlobal(
      Offset(caja.size.width, 0),
      ancestor: overlay,
    );
    return derecha.dx - izquierda.dx;
  }

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      alignmentOffset: Offset(_corrimiento, AppTheme.espacioXs),
      // Sin esto el panel queda en un UnconstrainedBox y conserva su ancho
      // natural: el ancho mínimo de abajo no tendría efecto visible.
      crossAxisUnconstrained: false,
      style: MenuStyle(
        minimumSize: WidgetStatePropertyAll(Size(_anchoBloque, 0)),
      ),
      menuChildren: [
        MenuItemButton(
          key: _claveOpcion,
          onPressed: widget.onVerPerfil,
          leadingIcon: const Icon(Icons.account_circle_outlined, size: 20),
          child: const Text(BarraPanel.textoMiPerfil),
        ),
        MenuItemButton(
          onPressed: widget.onCerrarSesion,
          leadingIcon: const Icon(Icons.logout, size: 20),
          child: const Text(BarraPanel.textoCerrarSesion),
        ),
      ],
      builder: (context, controlador, _) => Tooltip(
        message: 'Abrir menú de la cuenta',
        child: InkWell(
          key: BarraPanel.claveCuenta,
          borderRadius: BorderRadius.circular(AppTheme.radioPildora),
          onTap: () => _alternar(controlador),
          child: KeyedSubtree(key: _claveBloque, child: widget.bloque),
        ),
      ),
    );
  }
}

/// Ondas celestes tenues de la barra: una detrás del logo (arriba a la
/// izquierda) y otra que baja desde arriba a la derecha.
class _OndasBarraPanel extends CustomPainter {
  const _OndasBarraPanel();

  @override
  void paint(Canvas canvas, Size size) {
    final ancho = size.width;
    final alto = size.height;

    final izquierda = Path()
      ..moveTo(0, 0)
      ..lineTo(ancho * 0.30, 0)
      ..cubicTo(
        ancho * 0.22,
        alto * 0.10,
        ancho * 0.16,
        alto * 0.95,
        0,
        alto * 0.80,
      )
      ..close();
    canvas.drawPath(izquierda, Paint()..color = AppTheme.ondaBarraAdmin);

    final izquierdaSuave = Path()
      ..moveTo(ancho * 0.30, 0)
      ..lineTo(ancho * 0.38, 0)
      ..cubicTo(ancho * 0.28, alto * 0.20, ancho * 0.20, alto * 1.05, 0, alto)
      ..lineTo(0, alto * 0.80)
      ..cubicTo(
        ancho * 0.16,
        alto * 0.95,
        ancho * 0.22,
        alto * 0.10,
        ancho * 0.30,
        0,
      )
      ..close();
    canvas.drawPath(
      izquierdaSuave,
      Paint()..color = AppTheme.ondaBarraAdminSuave,
    );

    final derecha = Path()
      ..moveTo(ancho * 0.62, 0)
      ..cubicTo(
        ancho * 0.72,
        alto * 0.05,
        ancho * 0.74,
        alto * 0.45,
        ancho * 0.86,
        alto * 0.40,
      )
      ..cubicTo(ancho * 0.93, alto * 0.37, ancho * 0.97, alto * 0.15, ancho, 0)
      ..close();
    canvas.drawPath(derecha, Paint()..color = AppTheme.ondaBarraAdminSuave);
  }

  @override
  bool shouldRepaint(covariant _OndasBarraPanel oldDelegate) => false;
}
