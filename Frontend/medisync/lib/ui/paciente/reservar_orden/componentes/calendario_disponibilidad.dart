// Calendario mensual de disponibilidad de «Reservar Orden» (paciente web):
// los días con cupos disponibles se pintan en verde y son seleccionables;
// los días de atención sin cupos (todo reservado), en rojo; los días sin
// turno, en gris. Solo los verdes se pueden elegir. Arranca en el mes del día elegido (o
// del primer día disponible) y solo navega entre los meses con agenda.
import 'package:flutter/material.dart';

import '../../../../domain/models/disponibilidad.dart';
import '../../../estilos/app_theme.dart';
import '../reservar_orden_view_model.dart';
import '../../../../l10n/idioma_app.dart';

class CalendarioDisponibilidad extends StatefulWidget {
  const CalendarioDisponibilidad({
    super.key,
    required this.dias,
    required this.diaElegido,
    required this.onElegirDia,
    this.diasCompletos = const {},
    this.sinPaseValido,
  });

  /// RN-02: si la especialidad exige pase, dice qué días con cupo NO tienen
  /// un pase válido del paciente (vencido antes, en uso o sin pase). Esos
  /// días se pintan de morado y no se pueden elegir. null = no aplica.
  final bool Function(DateTime fecha)? sinPaseValido;

  static String get textoSinPaseValido => textosActuales.pacSinPaseValido;

  /// Días con al menos un horario libre (los demás se muestran en gris).
  final List<DiaDisponible> dias;

  /// Fechas de atención con todos los horarios reservados (en rojo).
  final Set<DateTime> diasCompletos;
  final DateTime? diaElegido;
  final ValueChanged<DiaDisponible> onElegirDia;

  /// Clave estable de la celda de un día (útil para tests).
  static Key claveDia(DateTime fecha) =>
      ValueKey('dia-calendario-${fecha.year}-${fecha.month}-${fecha.day}');

  static const claveMesAnterior = ValueKey('calendario-mes-anterior');
  static const claveMesSiguiente = ValueKey('calendario-mes-siguiente');

  @override
  State<CalendarioDisponibilidad> createState() =>
      _CalendarioDisponibilidadState();
}

class _CalendarioDisponibilidadState extends State<CalendarioDisponibilidad> {
  static const _iniciales = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

  late DateTime _mes; // primer día del mes visible

  @override
  void initState() {
    super.initState();
    _mes = _mesInicial();
  }

  @override
  void didUpdateWidget(CalendarioDisponibilidad viejo) {
    super.didUpdateWidget(viejo);
    // Otra agenda (cambio de médico): si el mes visible queda fuera del
    // rango con disponibilidad, se vuelve al mes inicial.
    if (!identical(viejo.dias, widget.dias) &&
        (_mes.isBefore(_primerMes) || _mes.isAfter(_ultimoMes))) {
      _mes = _mesInicial();
    }
  }

  static DateTime _inicioDeMes(DateTime fecha) =>
      DateTime(fecha.year, fecha.month);

  /// Fechas con atención (libres o completas): definen el rango de meses.
  Iterable<DateTime> get _fechasConAtencion =>
      widget.dias.map((dia) => dia.fecha).followedBy(widget.diasCompletos);

  DateTime get _primerMes => _fechasConAtencion.isEmpty
      ? _inicioDeMes(DateTime.now())
      : _inicioDeMes(
          _fechasConAtencion.reduce((a, b) => a.isBefore(b) ? a : b),
        );

  DateTime get _ultimoMes => _fechasConAtencion.isEmpty
      ? _inicioDeMes(DateTime.now())
      : _inicioDeMes(
          _fechasConAtencion.reduce((a, b) => a.isAfter(b) ? a : b),
        );

  DateTime _mesInicial() {
    final elegido = widget.diaElegido;
    return elegido != null ? _inicioDeMes(elegido) : _primerMes;
  }

  void _moverMes(int delta) =>
      setState(() => _mes = DateTime(_mes.year, _mes.month + delta));

  DiaDisponible? _disponibleEn(DateTime fecha) {
    for (final dia in widget.dias) {
      if (ReservarOrdenViewModel.mismoDia(dia.fecha, fecha)) return dia;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final paleta = AppTheme.paleta(context);
    final puedeRetroceder = _mes.isAfter(_primerMes);
    final puedeAvanzar = _mes.isBefore(_ultimoMes);
    final diasDelMes = DateTime(_mes.year, _mes.month + 1, 0).day;
    final huecosIniciales = _mes.weekday - 1; // semana de lunes a domingo
    final celdas = <Widget>[
      for (var i = 0; i < huecosIniciales; i++) const SizedBox.shrink(),
      for (var d = 1; d <= diasDelMes; d++)
        _celdaDia(DateTime(_mes.year, _mes.month, d)),
    ];
    while (celdas.length % 7 != 0) {
      celdas.add(const SizedBox.shrink());
    }

    return Container(
      padding: const EdgeInsets.all(AppTheme.espacioMd),
      decoration: BoxDecoration(
        color: AppTheme.paleta(context).superficie,
        borderRadius: BorderRadius.circular(AppTheme.radio),
        border: Border.all(color: AppTheme.paleta(context).borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                key: CalendarioDisponibilidad.claveMesAnterior,
                tooltip: textosActuales.pacMesAnterior,
                onPressed: puedeRetroceder ? () => _moverMes(-1) : null,
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  ReservarOrdenViewModel.tituloMes(_mes),
                  style: AppTheme.etiquetaCampo,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                key: CalendarioDisponibilidad.claveMesSiguiente,
                tooltip: textosActuales.pacMesSiguiente,
                onPressed: puedeAvanzar ? () => _moverMes(1) : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.espacioSm),
          Row(
            children: [
              for (final inicial in _iniciales)
                Expanded(
                  child: Text(
                    inicial,
                    textAlign: TextAlign.center,
                    style: AppTheme.textoSemanaCalendario,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppTheme.espacioXs),
          for (var fila = 0; fila < celdas.length; fila += 7)
            Row(
              children: [
                for (final celda in celdas.sublist(fila, fila + 7))
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: SizedBox(
                        height: AppTheme.altoCeldaCalendario,
                        child: celda,
                      ),
                    ),
                  ),
              ],
            ),
          const SizedBox(height: AppTheme.espacioSm),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppTheme.espacioMd,
            runSpacing: AppTheme.espacioXs,
            children: [
              _Referencia(
                color: esquema.tertiaryContainer,
                borde: esquema.onTertiaryContainer,
                texto: textosActuales.pacConCupos,
              ),
              _Referencia(
                color: esquema.errorContainer,
                borde: esquema.onErrorContainer,
                texto: textosActuales.pacSinCupos,
              ),
              _Referencia(
                color: paleta.fondoControl,
                borde: paleta.borde,
                texto: textosActuales.pacSinTurno,
              ),
              if (widget.sinPaseValido != null)
                _Referencia(
                  key: ValueKey('leyenda-sin-pase'),
                  color: esquema.secondaryContainer,
                  borde: esquema.onSecondaryContainer,
                  texto: CalendarioDisponibilidad.textoSinPaseValido,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _celdaDia(DateTime fecha) {
    final esquema = Theme.of(context).colorScheme;
    final paleta = AppTheme.paleta(context);
    final conCupo = _disponibleEn(fecha);
    // RN-02: con cupo pero sin pase válido para esa fecha → morado y no
    // seleccionable (el paciente ve por qué no lo deja).
    final sinPase = conCupo != null && (widget.sinPaseValido?.call(fecha) ?? false);
    final disponible = sinPase ? null : conCupo;
    final elegido = widget.diaElegido != null &&
        ReservarOrdenViewModel.mismoDia(widget.diaElegido!, fecha);
    final completo = conCupo == null &&
        widget.diasCompletos.any(
          (dia) => ReservarOrdenViewModel.mismoDia(dia, fecha),
        );
    final Color fondo;
    final Color texto;
    if (sinPase) {
      fondo = esquema.secondaryContainer;
      texto = esquema.onSecondaryContainer;
    } else if (completo) {
      fondo = esquema.errorContainer;
      texto = esquema.onErrorContainer;
    } else if (disponible == null) {
      fondo = paleta.fondoControl;
      texto = paleta.textoSecundario;
    } else if (elegido) {
      fondo = esquema.primary;
      texto = esquema.onPrimary;
    } else {
      fondo = esquema.tertiaryContainer;
      texto = esquema.onTertiaryContainer;
    }
    return Semantics(
      button: disponible != null,
      selected: elegido,
      enabled: disponible != null,
      label: sinPase
          ? textosActuales.pacDiaSinPase(fecha.day)
          : completo
          ? textosActuales.pacDiaSinCupos(fecha.day)
          : disponible == null
          ? textosActuales.pacDiaSinTurno(fecha.day)
          : textosActuales.pacDiaHorarios(
              fecha.day,
              textosActuales.pacHorarios(disponible.total),
            ),
      excludeSemantics: true,
      child: Material(
        key: CalendarioDisponibilidad.claveDia(fecha),
        color: fondo,
        borderRadius: BorderRadius.circular(AppTheme.radioCampo),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radioCampo),
          onTap: disponible == null
              ? null
              : () => widget.onElegirDia(disponible),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${fecha.day}',
                style: AppTheme.textoDiaCalendario.copyWith(color: texto),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ítem de la leyenda del calendario (muestra de color + texto).
class _Referencia extends StatelessWidget {
  const _Referencia({
    super.key,
    required this.color,
    required this.borde,
    required this.texto,
  });

  final Color color;
  final Color borde;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(AppTheme.espacioXs),
            border: Border.all(color: borde),
          ),
        ),
        const SizedBox(width: AppTheme.espacioXs),
        Flexible(child: Text(texto, style: AppTheme.textoAyudaCampo)),
      ],
    );
  }
}
