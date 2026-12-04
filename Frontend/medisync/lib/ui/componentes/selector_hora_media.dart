import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../estilos/app_theme.dart';
import '../../l10n/idioma_app.dart';

/// Abre el reloj de selección de hora en la grilla de 30 minutos (D-2):
/// visor «HH : MM», switch AM/PM, esfera analógica (manecilla corta = hora,
/// larga = minutos) y, debajo, dos botones para los minutos: `00` y `30`.
/// Devuelve `null` si el usuario cancela.
///
/// Reemplaza a `showTimePicker`, que permite cualquier minuto; así el
/// funcionario no puede elegir una hora que el backend rechazaría.
Future<TimeOfDay?> mostrarSelectorHoraMedia({
  required BuildContext context,
  TimeOfDay? horaInicial,
  String? titulo,
}) {
  return showDialog<TimeOfDay>(
    context: context,
    builder: (_) => SelectorHoraMedia(horaInicial: horaInicial, titulo: titulo),
  );
}

/// Diálogo con visor «HH : MM», switch AM/PM, esfera y botones de minutos.
class SelectorHoraMedia extends StatefulWidget {
  /// Sin [titulo], «Seleccionar hora» en el idioma en uso.
  SelectorHoraMedia({super.key, this.horaInicial, String? titulo})
    : titulo = titulo ?? tituloPorDefecto;

  static String get tituloPorDefecto => textosActuales.horaSeleccionar;
  static String get botonCancelar => textosActuales.comunCancelar;
  static String get botonAceptar => textosActuales.comunAceptar;
  static const textoAm = 'AM';
  static const textoPm = 'PM';

  /// Minutos permitidos por la grilla de 30 minutos.
  static const minutosPermitidos = [0, 30];

  final TimeOfDay? horaInicial;
  final String titulo;

  @override
  State<SelectorHoraMedia> createState() => _SelectorHoraMediaState();
}

class _SelectorHoraMediaState extends State<SelectorHoraMedia> {
  static const _horaPorDefecto = 9;

  // Geometría de la esfera (en píxeles lógicos).
  static const _diametro = 256.0;
  static const _radioNumeros = 104.0;
  static const _diametroNumero = 36.0;

  /// Ancho del contenido del diálogo: la esfera + 30 px de aire por lado.
  static const _anchoContenido = _diametro + 60;
  static const _largoHoras = 56.0;
  static const _largoMinutos = 84.0;

  static const _altoBotonMinuto = 56.0;
  static const _anchoSwitch = 128.0;
  static const _altoSwitch = 36.0;
  static const _duracionCambio = Duration(milliseconds: 250);

  late int _hora;
  late int _minuto;

  bool get _esPm => _hora >= 12;

  @override
  void initState() {
    super.initState();
    final inicial = widget.horaInicial;
    _hora = inicial?.hour ?? _horaPorDefecto;
    // Una hora inicial desalineada se lleva a la media hora anterior.
    _minuto = (inicial?.minute ?? 0) >= 30 ? 30 : 0;
  }

  static String _dosDigitos(int valor) => valor.toString().padLeft(2, '0');

  /// Rótulo de la marca en la esfera, como un reloj de pared: arriba «12»
  /// (en vez de «00», que se confundía) y el resto sin cero adelante.
  static String _rotuloEsfera(int hora) {
    final marca = hora % 12;
    return marca == 0 ? '12' : '$marca';
  }

  /// Cambia de mitad del día conservando la posición en la esfera
  /// (p. ej. 09 AM ↔ 21 PM).
  void _elegirMitad({required bool pm}) {
    if (pm == _esPm) return;
    setState(() => _hora = _hora % 12 + (pm ? 12 : 0));
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return AlertDialog(
      title: Text(widget.titulo),
      // Con scroll por si la pantalla es baja (el reloj no se recorta).
      content: SingleChildScrollView(
        // Ancho fijo del recuadro: aire a los costados; el contenido queda
        // centrado con su tamaño original.
        child: SizedBox(
          width: _anchoContenido,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _visor(tema),
              const SizedBox(height: AppTheme.espacioMd),
              _switchAmPm(tema),
              const SizedBox(height: AppTheme.espacioMd),
              _esfera(tema),
              const SizedBox(height: AppTheme.espacioLg),
              _botonesMinutos(tema),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(SelectorHoraMedia.botonCancelar),
        ),
        FilledButton(
          key: const Key('selector-hora-aceptar'),
          onPressed: () =>
              Navigator.of(context)
                  .pop(TimeOfDay(hour: _hora, minute: _minuto)),
          child: Text(SelectorHoraMedia.botonAceptar),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------- visor

  /// Visor de sólo lectura: la hora (resaltada, la maneja la esfera) y los
  /// minutos (los manejan los botones de abajo).
  Widget _visor(ThemeData tema) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _casillaVisor(
          tema,
          clave: const Key('visor-horas'),
          texto: _dosDigitos(_hora),
          resaltada: true,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppTheme.espacioSm),
          child: Text(
            ':',
            style: tema.textTheme.displayMedium?.copyWith(
              color: AppTheme.paleta(context).texto,
            ),
          ),
        ),
        _casillaVisor(
          tema,
          clave: const Key('visor-minutos'),
          texto: _dosDigitos(_minuto),
          resaltada: false,
        ),
      ],
    );
  }

  Widget _casillaVisor(
    ThemeData tema, {
    required Key clave,
    required String texto,
    required bool resaltada,
  }) {
    return Container(
      key: clave,
      width: 96,
      height: 80,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: resaltada ? AppTheme.paleta(context).primarioSuave : AppTheme.paleta(context).fondoControl,
        borderRadius: BorderRadius.circular(AppTheme.radio),
        border: resaltada
            ? Border.all(
                color: AppTheme.paleta(context).primario,
                width: AppTheme.grosorBordeSeleccion,
              )
            : null,
      ),
      child: Text(
        texto,
        style: tema.textTheme.displayMedium?.copyWith(
          color: resaltada ? AppTheme.paleta(context).primario : AppTheme.paleta(context).texto,
        ),
      ),
    );
  }

  // -------------------------------------------------------------- AM / PM

  /// Switch tipo píldora: la pastilla azul se desliza hacia AM o PM.
  Widget _switchAmPm(ThemeData tema) {
    const mitad = _anchoSwitch / 2;
    final radio = BorderRadius.circular(_altoSwitch / 2);

    Widget opcion(String texto, {required bool pm}) {
      final activa = pm == _esPm;
      return Expanded(
        child: InkWell(
          key: Key(pm ? 'selector-pm' : 'selector-am'),
          borderRadius: radio,
          onTap: () => _elegirMitad(pm: pm),
          child: Center(
            child: AnimatedDefaultTextStyle(
              duration: _duracionCambio,
              style: (tema.textTheme.labelLarge ?? const TextStyle()).copyWith(
                fontWeight: FontWeight.w600,
                color: activa ? AppTheme.paleta(context).superficie : AppTheme.paleta(context).textoSecundario,
              ),
              child: Text(texto),
            ),
          ),
        ),
      );
    }

    return Container(
      width: _anchoSwitch,
      height: _altoSwitch,
      decoration: BoxDecoration(
        color: AppTheme.paleta(context).fondoControl,
        borderRadius: radio,
        border: Border.all(color: AppTheme.paleta(context).borde),
      ),
      child: Stack(
        children: [
          AnimatedPositioned(
            duration: _duracionCambio,
            curve: Curves.easeOut,
            left: _esPm ? mitad : 0,
            top: 0,
            bottom: 0,
            width: mitad,
            child: Container(
              decoration: BoxDecoration(
                color: AppTheme.paleta(context).primario,
                borderRadius: radio,
              ),
            ),
          ),
          Material(
            type: MaterialType.transparency,
            child: Row(
              children: [
                opcion(SelectorHoraMedia.textoAm, pm: false),
                opcion(SelectorHoraMedia.textoPm, pm: true),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------------------- esfera

  /// Centro del número en la marca [indice] (0–11) de la esfera; la marca 0
  /// queda arriba, sentido horario.
  static Offset _posicionMarca(int indice) {
    final angulo = 2 * math.pi * indice / 12;
    const centro = _diametro / 2;
    return Offset(
      centro + _radioNumeros * math.sin(angulo),
      centro - _radioNumeros * math.cos(angulo),
    );
  }

  /// Traduce un toque o arrastre sobre la esfera a la hora de la mitad del
  /// día elegida en el switch.
  void _seleccionarEn(Offset punto) {
    const centro = _diametro / 2;
    var angulo = math.atan2(punto.dx - centro, -(punto.dy - centro));
    if (angulo < 0) angulo += 2 * math.pi;
    final indice = (angulo / (2 * math.pi / 12)).round() % 12;
    setState(() => _hora = indice + (_esPm ? 12 : 0));
  }

  /// Ángulos de las manecillas (radianes, 0 = arriba, sentido horario). La
  /// de horas avanza con los minutos, como un reloj real (9:30 queda entre
  /// el 9 y el 10).
  double get _anguloHoras => 2 * math.pi * ((_hora % 12) + _minuto / 60) / 12;
  double get _anguloMinutos => 2 * math.pi * _minuto / 60;

  Widget _esfera(ThemeData tema) {
    final base = _esPm ? 12 : 0;
    return GestureDetector(
      key: const Key('selector-hora-esfera'),
      behavior: HitTestBehavior.opaque,
      onTapUp: (detalle) => _seleccionarEn(detalle.localPosition),
      onPanStart: (detalle) => _seleccionarEn(detalle.localPosition),
      onPanUpdate: (detalle) => _seleccionarEn(detalle.localPosition),
      child: Container(
        width: _diametro,
        height: _diametro,
        decoration:  BoxDecoration(
          color: AppTheme.paleta(context).fondoControl,
          shape: BoxShape.circle,
        ),
        child: Stack(
          children: [
            for (var indice = 0; indice < 12; indice++)
              _numero(tema, base + indice),
            // Las manecillas van encima de los números y se animan juntas
            // (dx = ángulo de horas, dy = ángulo de minutos).
            Positioned.fill(
              child: IgnorePointer(
                child: TweenAnimationBuilder<Offset>(
                  tween: Tween(end: Offset(_anguloHoras, _anguloMinutos)),
                  duration: _duracionCambio,
                  curve: Curves.easeOut,
                  builder: (context, angulos, _) => CustomPaint(
                    painter: _PintorManecillas(
                      anguloHoras: angulos.dx,
                      anguloMinutos: angulos.dy,
                      largoHoras: _largoHoras,
                      largoMinutos: _largoMinutos,
                      primario: AppTheme.paleta(context).primario,
                      superficie: AppTheme.paleta(context).superficie,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _numero(ThemeData tema, int hora) {
    final centro = _posicionMarca(hora % 12);
    final seleccionado = hora == _hora;
    return Positioned(
      left: centro.dx - _diametroNumero / 2,
      top: centro.dy - _diametroNumero / 2,
      width: _diametroNumero,
      height: _diametroNumero,
      // Los toques los resuelve la esfera por ángulo.
      child: IgnorePointer(
        child: AnimatedContainer(
          key: Key('selector-hora-$hora'),
          duration: _duracionCambio,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: seleccionado ? AppTheme.paleta(context).primarioSuave : Colors.transparent,
          ),
          // La esfera rotula como un reloj (12, 1, 2 … 11); el visor
          // muestra la hora real en 24 h (p. ej. PM + 2 → «14»).
          child: Text(
            _rotuloEsfera(hora),
            style: tema.textTheme.bodyLarge?.copyWith(
              fontWeight: seleccionado ? FontWeight.w700 : FontWeight.w400,
              color: seleccionado ? AppTheme.paleta(context).primario : AppTheme.paleta(context).texto,
            ),
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------- minutos

  /// Minutos: dos botones, `00` y `30` (grilla de 30 minutos), del ancho de
  /// la esfera.
  Widget _botonesMinutos(ThemeData tema) {
    return SizedBox(
      width: _diametro,
      child: Row(
        children: [
          for (final (indice, minuto)
              in SelectorHoraMedia.minutosPermitidos.indexed) ...[
            if (indice > 0) const SizedBox(width: AppTheme.espacioMd),
            Expanded(child: _botonMinuto(tema, minuto)),
          ],
        ],
      ),
    );
  }

  /// Botón de minuto con efecto ola (ripple de `InkWell`) al pulsarlo y
  /// cambio de color animado al quedar seleccionado.
  Widget _botonMinuto(ThemeData tema, int minuto) {
    final seleccionado = minuto == _minuto;
    final radio = BorderRadius.circular(AppTheme.radio);
    return AnimatedContainer(
      key: Key('selector-minuto-$minuto'),
      duration: _duracionCambio,
      curve: Curves.easeOut,
      height: _altoBotonMinuto,
      decoration: BoxDecoration(
        color: seleccionado ? AppTheme.paleta(context).primario : AppTheme.paleta(context).fondoControl,
        borderRadius: radio,
      ),
      // Material transparente encima del fondo: la ola se pinta sobre él.
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radio,
          splashColor: (seleccionado ? AppTheme.paleta(context).superficie : AppTheme.paleta(context).primario)
              .withValues(alpha: 0.3),
          highlightColor: Colors.transparent,
          onTap: () => setState(() => _minuto = minuto),
          child: Center(
            child: AnimatedDefaultTextStyle(
              duration: _duracionCambio,
              style: (tema.textTheme.headlineMedium ?? const TextStyle())
                  .copyWith(
                    fontWeight: seleccionado
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: seleccionado ? AppTheme.paleta(context).superficie : AppTheme.paleta(context).texto,
                  ),
              child: Text(_dosDigitos(minuto)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Manecillas del reloj: la corta y gruesa marca la hora, la larga y fina
/// los minutos; ambas con punta de flecha.
class _PintorManecillas extends CustomPainter {
  const _PintorManecillas({
    required this.anguloHoras,
    required this.anguloMinutos,
    required this.largoHoras,
    required this.largoMinutos,
    required this.primario,
    required this.superficie,
  });

  final double anguloHoras;
  final double anguloMinutos;
  final double largoHoras;
  final double largoMinutos;
  final Color primario;
  final Color superficie;

  @override
  void paint(Canvas canvas, Size size) {
    final centro = size.center(Offset.zero);
    _manecilla(canvas, centro, anguloMinutos, largoMinutos, grosor: 3);
    _manecilla(canvas, centro, anguloHoras, largoHoras, grosor: 6);
    canvas.drawCircle(centro, 6, Paint()..color = primario);
    canvas.drawCircle(centro, 2.5, Paint()..color = superficie);
  }

  void _manecilla(
    Canvas canvas,
    Offset centro,
    double angulo,
    double largo, {
    required double grosor,
  }) {
    final direccion = Offset(math.sin(angulo), -math.cos(angulo));
    final normal = Offset(-direccion.dy, direccion.dx);
    final punta = centro + direccion * largo;
    final largoFlecha = grosor * 2.6;
    final baseFlecha = punta - direccion * largoFlecha;

    canvas.drawLine(
      centro,
      baseFlecha,
      Paint()
        ..color = primario
        ..strokeWidth = grosor
        ..strokeCap = StrokeCap.round,
    );
    final flecha = Path()
      ..moveTo(punta.dx, punta.dy)
      ..lineTo(
        (baseFlecha + normal * grosor * 1.4).dx,
        (baseFlecha + normal * grosor * 1.4).dy,
      )
      ..lineTo(
        (baseFlecha - normal * grosor * 1.4).dx,
        (baseFlecha - normal * grosor * 1.4).dy,
      )
      ..close();
    canvas.drawPath(flecha, Paint()..color = primario);
  }

  @override
  bool shouldRepaint(_PintorManecillas anterior) =>
      anterior.anguloHoras != anguloHoras ||
      anterior.anguloMinutos != anguloMinutos ||
      anterior.largoHoras != largoHoras ||
      anterior.largoMinutos != largoMinutos ||
      anterior.primario != primario ||
      anterior.superficie != superficie;
}
