import 'package:flutter/material.dart';

import '../../../data/repositories/notificaciones_repo.dart';
import '../../../data/services/sesion_actual.dart';
import '../../compartidas/cuenta/seccion_cuenta.dart';
import '../../estilos/app_theme.dart';
import '../../estilos/tema_inicio.dart';
import '../acciones_usuario.dart';
import '../avatar_usuario.dart';
import '../confirmar_cierre_sesion.dart';
import '../barra_navegacion.dart';
import 'campana_notificaciones.dart';
import '../../../l10n/idioma_app.dart';

/// Barra superior de los paneles por rol (administrador, funcionario).
///
/// Arriba, centrado, el [rotulo] (p. ej. «Administrador - MediSync»). Debajo,
/// el logo a la izquierda (centrado en el alto completo de la barra), la
/// navegación centrada y la cuenta («nombre ▾», con «Mi perfil»,
/// «Preferencias», «Seguridad», el tema y «Cerrar sesión») a la derecha. Unas ondas
/// celestes tenues decoran el fondo.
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
    this.onAbrirCuenta,
    this.onCerrarSesion,
    this.sesion,
    this.repositorioNotificaciones,
  });

  static String get textoMiPerfil => textosActuales.perfilTitulo;
  static String get textoCerrarSesion => textosActuales.comunCerrarSesion;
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

  /// Estilo de navegación basado en la paleta activa.
  static ButtonStyle estiloOpcion(
    bool seleccionada, {
    required PaletaInicio paleta,
  }) {
    return TextButton.styleFrom(
      minimumSize: const Size(48, 44),
      foregroundColor: seleccionada ? paleta.primario : paleta.texto,
      backgroundColor: seleccionada ? paleta.primarioSuave : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radio),
      ),
      textStyle:
          (seleccionada
                  ? AppTheme.textoNavegacionPublicaActiva
                  : AppTheme.textoNavegacionAdmin)
              .copyWith(color: seleccionada ? paleta.primario : paleta.texto),
    );
  }

  final String rotulo;

  /// Nombre de la cuenta cuando no hay sesión (con sesión se muestra el de
  /// la sesión, ver [_nombre]).
  final String nombreUsuario;
  final Widget opcionesExtendidas;
  final double anchoOpcionesExtendidas;
  final Widget opcionesCompactas;

  /// Abre una pantalla del área de la cuenta (Mi perfil, Preferencias o
  /// Seguridad) elegida en el menú.
  final ValueChanged<SeccionCuenta>? onAbrirCuenta;
  final VoidCallback? onCerrarSesion;

  /// Sesión del usuario: con ella el avatar de la cuenta muestra su foto de
  /// perfil (o sus iniciales); sin sesión (tests), el ícono de persona.
  final SesionActual? sesion;

  /// Para tests; si no, la campana usa el repo HTTP con el JWT de [sesion].
  final NotificacionesRepo? repositorioNotificaciones;

  /// Nombre que muestra la cuenta: el de la sesión iniciada o, sin ella,
  /// [nombreUsuario].
  String get _nombre => nombreParaBarra(sesion, nombreUsuario);

  /// Campana de notificaciones, avatar, separaciones y flecha de la cuenta
  /// (sin el nombre).
  static const _anchoCuentaSinNombre =
      AppTheme.ladoBotonCampana +
      AppTheme.altoTapMinimo +
      // bloque: margen, foto, separación, flecha (20) y margen
      AppTheme.espacioXs +
      AppTheme.ladoIconoIndicadorAdmin +
      AppTheme.espacioSm +
      20 +
      AppTheme.espacioXs;

  @override
  Size get preferredSize => const Size.fromHeight(AppTheme.altoBarraAdmin);

  Widget _cuenta(
    BuildContext context,
    double anchoMaximoNombre, {
    required bool angosta,
  }) => _CuentaPanel(
    onAbrirCuenta: onAbrirCuenta,
    onCerrarSesion: onCerrarSesion,
    // En pantallas angostas no entra ensanchado: el menú se alinea por
    // el borde derecho.
    ensanchar: !angosta,
    identidad: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Foto de perfil de la sesión (o sus iniciales; sin
        // sesión, el ícono de persona), con el borde de la barra.
        DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppTheme.paleta(context).borde),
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
            style: AppTheme.textoNavegacionAdmin.copyWith(
              color: AppTheme.paleta(context).texto,
            ),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final paleta = AppTheme.paleta(context);
    final oscuro = Theme.of(context).brightness == Brightness.dark;
    final logo = Image.asset(
      BarraNavegacion.rutaLogo,
      key: const ValueKey('medisync-logo'),
      height: AppTheme.altoBarraAdmin - AppTheme.espacioSm * 2,
      fit: BoxFit.contain,
      semanticLabel: 'MediSync',
    );
    return Material(
      color: paleta.superficie,
      child: SafeArea(
        bottom: false,
        child: Container(
          height: AppTheme.altoBarraAdmin,
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: paleta.borde)),
          ),
          child: CustomPaint(
            painter: _OndasBarraPanel(
              fondo: Theme.of(context).brightness == Brightness.dark
                  ? paleta.primarioSuave
                  : AppTheme.ondaBarraAdmin,
              fondoSuave: Theme.of(context).brightness == Brightness.dark
                  ? paleta.fondoHero
                  : AppTheme.ondaBarraAdminSuave,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final angosta = constraints.maxWidth < AppTheme.anchoMovil;
                final margen = angosta
                    ? AppTheme.espacioSm
                    : AppTheme.espacioLg;
                final anchoLogo = angosta
                    ? AppTheme.anchoLogoBarraAdminCompacta
                    : AppTheme.anchoLogoBarraAdmin;
                final anchoMaximoNombre = angosta ? 60.0 : 180.0;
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
                final cuenta = Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Campana de notificaciones pegada a la izquierda de la
                    // cuenta.
                    CampanaNotificaciones(
                      sesion: sesion,
                      repositorio: repositorioNotificaciones,
                    ),
                    _cuenta(context, anchoMaximoNombre, angosta: angosta),
                  ],
                );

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
                              style: AppTheme.rotuloBarraAdmin.copyWith(
                                color: paleta.texto,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: margen),
                        child: extendida
                            // Navegación centrada en la barra, con la cuenta
                            // medida de verdad (el bloque puede ensancharse
                            // hasta el ancho de su menú).
                            ? CustomMultiChildLayout(
                                delegate: _NavegacionCentrada(anchoLogo),
                                children: [
                                  LayoutId(
                                    id: _ParteBarra.navegacion,
                                    // Red de seguridad: si la medición queda
                                    // corta, se achica en vez de desbordar.
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: opcionesExtendidas,
                                    ),
                                  ),
                                  LayoutId(
                                    id: _ParteBarra.cuenta,
                                    child: cuenta,
                                  ),
                                ],
                              )
                            : Row(
                                children: [
                                  // Lugar del logo: se dibuja aparte (ver
                                  // abajo) para centrarlo en el alto completo
                                  // de la barra.
                                  SizedBox(width: anchoLogo),
                                  const Spacer(),
                                  opcionesCompactas,
                                  cuenta,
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
                        child: oscuro
                            ? ColorFiltered(
                                colorFilter: ColorFilter.mode(
                                  paleta.texto,
                                  BlendMode.srcIn,
                                ),
                                child: logo,
                              )
                            : logo,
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

enum _ParteBarra { navegacion, cuenta }

/// Fila de la barra extendida: la cuenta a la derecha y la navegación
/// centrada respecto de toda la fila (no del espacio entre el logo y la
/// cuenta, que es más ancha). Si centrada pisaría el logo o la cuenta, se
/// corre lo justo para no hacerlo.
class _NavegacionCentrada extends MultiChildLayoutDelegate {
  _NavegacionCentrada(this.anchoLogo);

  final double anchoLogo;

  @override
  void performLayout(Size size) {
    final cuenta = layoutChild(_ParteBarra.cuenta, BoxConstraints.loose(size));
    positionChild(
      _ParteBarra.cuenta,
      Offset(size.width - cuenta.width, (size.height - cuenta.height) / 2),
    );
    // Lugar libre entre el logo y la cuenta.
    final inicio = anchoLogo;
    final fin = size.width - cuenta.width;
    final libre = fin - inicio;
    final navegacion = layoutChild(
      _ParteBarra.navegacion,
      BoxConstraints.loose(Size(libre > 0 ? libre : 0, size.height)),
    );
    final centrada = (size.width - navegacion.width) / 2;
    final ultima = fin - navegacion.width;
    final x = centrada < inicio
        ? inicio
        : centrada > ultima
        ? (ultima < inicio ? inicio : ultima)
        : centrada;
    positionChild(
      _ParteBarra.navegacion,
      Offset(x, (size.height - navegacion.height) / 2),
    );
  }

  @override
  bool shouldRelayout(_NavegacionCentrada oldDelegate) =>
      oldDelegate.anchoLogo != anchoLogo;
}

/// Cuenta de la barra: el bloque (foto + nombre ▾) que abre el menú con
/// «Mi perfil», «Preferencias», «Seguridad» y «Cerrar sesión». El menú queda
/// alineado con el bloque: mismos bordes y mismo ancho (en pantallas anchas
/// el bloque toma el ancho natural del menú). Si aun así el bloque queda
/// más angosto (pantallas chicas), el menú crece hacia la izquierda y
/// conserva el borde derecho del bloque.
class _CuentaPanel extends StatefulWidget {
  const _CuentaPanel({
    required this.identidad,
    required this.ensanchar,
    required this.onAbrirCuenta,
    required this.onCerrarSesion,
  });

  /// Foto + nombre; el bloque le agrega la flecha ▾.
  final Widget identidad;

  /// Si el bloque toma el ancho natural del menú (pantallas anchas): así el
  /// menú coincide con él en ambos bordes.
  final bool ensanchar;
  final ValueChanged<SeccionCuenta>? onAbrirCuenta;
  final VoidCallback? onCerrarSesion;

  @override
  State<_CuentaPanel> createState() => _CuentaPanelState();
}

class _CuentaPanelState extends State<_CuentaPanel> {
  final _claveBloque = GlobalKey();
  final _claveOpcion = GlobalKey();
  final _claveMedida = GlobalKey();
  double _anchoBloque = 0;

  /// Ancho mínimo del bloque (en sus coordenadas locales) para igualar el
  /// ancho natural del menú; 0 si no se ensancha.
  double _anchoMinimoBloque = 0;

  /// Tras cada dibujo: el ancho natural del menú (medido con una copia
  /// invisible de sus opciones) llevado a la escala del bloque. El menú se
  /// dibuja en un overlay que puede no tener la escala del panel, por eso
  /// se divide por la proporción overlay/local del bloque.
  void _medirMenu(Duration _) {
    if (!mounted) return;
    var minimo = 0.0;
    final medida = _claveMedida.currentContext?.findRenderObject();
    final bloque = _claveBloque.currentContext?.findRenderObject();
    if (widget.ensanchar &&
        medida is RenderBox &&
        medida.hasSize &&
        bloque is RenderBox &&
        bloque.hasSize &&
        bloque.size.width > 0) {
      final proporcion = _anchoEnOverlay(_claveBloque) / bloque.size.width;
      if (proporcion > 0) minimo = medida.size.width / proporcion;
    }
    if ((minimo - _anchoMinimoBloque).abs() > 0.5) {
      setState(() => _anchoMinimoBloque = minimo);
    }
  }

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

  /// Opciones del menú. Con [medir] arma la copia invisible (sin claves ni
  /// acciones) que sirve para conocer el ancho natural del menú.
  List<Widget> _opciones({bool medir = false}) {
    final tema = TemaInicioScope.maybeOf(context);
    return [
      for (final seccion in SeccionCuenta.values)
        // La primera opción sirve también para medir el ancho del menú.
        KeyedSubtree(
          key: !medir && seccion == SeccionCuenta.perfil ? _claveOpcion : null,
          child: MenuItemButton(
            key: medir ? null : seccion.clave,
            onPressed: medir
                ? () {}
                : widget.onAbrirCuenta == null
                ? null
                : () => widget.onAbrirCuenta!(seccion),
            leadingIcon: Icon(seccion.icono, size: 20),
            child: Text(seccion.texto),
          ),
        ),
      if (tema != null)
        MenuItemButton(
          onPressed: medir ? () {} : tema.alternar,
          leadingIcon: Icon(
            tema.oscuro ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            size: 20,
          ),
          child: Text(
            tema.oscuro
                ? context.textos.temaModoClaro
                : context.textos.temaModoOscuro,
          ),
        ),
      MenuItemButton(
        onPressed: medir
            ? () {}
            : widget.onCerrarSesion == null
            ? null
            : () => ConfirmarCierreSesion.preguntar(
                context,
                widget.onCerrarSesion,
              ),
        leadingIcon: const Icon(Icons.logout, size: 20),
        child: Text(BarraPanel.textoCerrarSesion),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback(_medirMenu);
    // Foto + nombre a la izquierda y la flecha al borde derecho: si el
    // bloque se ensancha, el espacio extra queda entre el nombre y la flecha.
    final bloque = ConstrainedBox(
      constraints: BoxConstraints(minWidth: _anchoMinimoBloque),
      child: IntrinsicWidth(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.espacioXs),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              widget.identidad,
              Icon(
                Icons.keyboard_arrow_down,
                size: 20,
                color: AppTheme.paleta(context).texto,
              ),
            ],
          ),
        ),
      ),
    );
    return MenuAnchor(
      alignmentOffset: Offset(_corrimiento, AppTheme.espacioXs),
      // Sin esto el panel queda en un UnconstrainedBox y conserva su ancho
      // natural: el ancho mínimo de abajo no tendría efecto visible.
      crossAxisUnconstrained: false,
      style: MenuStyle(
        minimumSize: WidgetStatePropertyAll(Size(_anchoBloque, 0)),
      ),
      menuChildren: _opciones(),
      builder: (context, controlador, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Tooltip(
            message: context.textos.cuentaAbrirMenu,
            child: InkWell(
              key: BarraPanel.claveCuenta,
              borderRadius: BorderRadius.circular(AppTheme.radioPildora),
              onTap: () => _alternar(controlador),
              child: KeyedSubtree(key: _claveBloque, child: bloque),
            ),
          ),
          // Copia invisible de las opciones: no ocupa lugar ni recibe foco
          // ni toques; solo se mide.
          Offstage(
            child: ExcludeFocus(
              child: ExcludeSemantics(
                child: IgnorePointer(
                  child: IntrinsicWidth(
                    key: _claveMedida,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: _opciones(medir: true),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ondas celestes tenues de la barra: una detrás del logo (arriba a la
/// izquierda) y otra que baja desde arriba a la derecha.
class _OndasBarraPanel extends CustomPainter {
  const _OndasBarraPanel({required this.fondo, required this.fondoSuave});

  final Color fondo;
  final Color fondoSuave;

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
    canvas.drawPath(izquierda, Paint()..color = fondo);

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
    canvas.drawPath(izquierdaSuave, Paint()..color = fondoSuave);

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
    canvas.drawPath(derecha, Paint()..color = fondoSuave);
  }

  @override
  bool shouldRepaint(covariant _OndasBarraPanel oldDelegate) =>
      fondo != oldDelegate.fondo || fondoSuave != oldDelegate.fondoSuave;
}
