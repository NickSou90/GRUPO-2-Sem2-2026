// Presentación de reservas del paciente en las pantallas MÓVILES (M1.2 del
// plan Móvil 4 · consolidación §2.1): sustituye al modelo de dominio
// `ReservaPaciente` retirado por la unificación de firmas D-5 con la web.
//
// Lo que era CAMPO de dominio en el móvil (`ReservaPaciente`: nombres de
// médico/especialidad/consultorio embebidos, id «MS-74921», estado «confirmada»)
// muere en la capa de presentación:
//   · código demo `MS-<id>` — formato de presentación del id numérico de la
//     `Reserva` web (el checklist E2E MS-74921 sigue aplicando literalmente);
//   · badge/etiqueta del estado — `EstadoReserva.etiqueta` de la web
//     (RESERVADO→'Confirmada', CANCELADO→'Cancelada', EMITIDO→'Emitida');
//   · nombres — resueltos POR CONTEXTO (`TurnoReservable.nombre*` del turno
//     reservado — el wizard lo trae — o vía `CatalogoReserva` con el
//     turnoId→turno / id→referencia), nunca como campos del dominio. Igual
//     que la web: con HTTP sin congelar nombres cae a «Médico `#<id>`» /
//     «Consultorio `<id>`» (doc-comment del `ReservaRepoHttp` y del web CU 2.2).
import '../../../../domain/models/catalogo_reserva.dart';
import '../../../../domain/models/disponibilidad.dart';
import '../../../../domain/models/filtro_historial.dart';
import '../../../../domain/models/reserva.dart';
import '../../../l10n/idioma_app.dart';

/// Vista de presentación de una `Reserva` para las pantallas móviles
/// (portal, hoja «Mis reservas» y ticket de confirmación). Inmutable y sin
/// lógica fuera del formato de presentación.
class VistaReserva {
  const VistaReserva(
    this.reserva, {
    this.turno,
    this.turnos = const [],
    this.catalogo,
  });

  /// Reserva del contrato web (shape D-5). El `id` es el «Código» del
  /// ticket: la demo lo muestra como `MS-<id>`.
  final Reserva reserva;

  /// Contexto del wizard (M1.4): el `TurnoReservable` del turno reservado.
  /// Con HTTP están vacíos los nombres — no se inventan.
  final TurnoReservable? turno;

  /// Turnos de la agenda (portal M1.4: de `listarTurnosHabilitados`): la
  /// `Reserva` del contrato no trae consultorio/médico, solo `turnoId` — el
  /// nombre se resuelve por ese mapa de contexto.
  final List<TurnoReservable> turnos;

  /// Catálogo (`CatalogoReserva`): especialidades/consultorios por id para
  /// la resolución con el catálogo cargado del repo.
  final CatalogoReserva? catalogo;

  /// Turno de la reserva por contexto: el dado, o el de `turnos` con el
  /// mismo `turnoId` (portal). null → todo cae a los fallbacks «`#<id>`».
  TurnoReservable? get turnoReservado {
    final directo = turno;
    if (directo != null) return directo;
    for (final candidato in turnos) {
      if (candidato.id == reserva.turnoId) return candidato;
    }
    return null;
  }

  /// Código de presentación del ticket: «MS-74921» (formato demo del
  /// mockup sobre el id numérico del contrato).
  String get codigo => 'MS-${reserva.id}';

  /// Etiqueta es-UY del estado (badge): `EstadoReserva.etiqueta`.
  String get etiquetaEstado => reserva.estado.etiqueta;

  /// Especialidad: nombre del turno de contexto (la misma cadena que
  /// `medico` y `consultorio` usan para `turnos:` vía `turnoReservado`);
  /// si no, del catálogo; último recurso «Especialidad `#<id>`» (sin
  /// inventar datos).
  String get especialidad =>
      reserva.nombreEspecialidad ??
      turnoReservado?.nombreEspecialidad ??
      _nombreEspecialidadDeCatalogo() ??
      textosActuales.pacEspecialidadNumero(reserva.especialidadId ?? turnoReservado?.especialidadId ?? '?');

  /// Consultorio: nombre del turno; si no, del catálogo («Consultorio N»
  /// con el `ReferenciaConsultorio.nombre` ya resuelto por el repo); último
  /// recurso «Consultorio `<id>`».
  String get consultorio =>
      reserva.nombreConsultorio ??
      turnoReservado?.nombreConsultorio ??
      _nombreConsultorioDeCatalogo() ??
      _consultorioFallback();

  /// Médico: el nombre que trae la propia reserva (detalle del backend);
  /// si no, el del turno de contexto; sin ninguno cae a «Médico `#<id>`»
  /// como doc la web (§7.2.3).
  String get medico =>
      reserva.nombreMedico ??
      turnoReservado?.nombreMedico ??
      textosActuales.pacMedicoNumero(reserva.medicoId ?? turnoReservado?.medicoId ?? '?');

  /// Foto del médico: la de la reserva o la del turno de contexto; `null`
  /// muestra sus iniciales.
  String? get urlFotoMedico =>
      reserva.urlFotoMedico ?? turnoReservado?.urlFotoMedico;

  /// Línea de lugar del mockup: «Consultorio 3 · Orden MS-74921 · Número 7».
  String get lugar =>
      textosActuales.pacLugarReserva(consultorio, codigo, reserva.numeroEnTurno);

  String? _nombreEspecialidadDeCatalogo() {
    final id = reserva.especialidadId ?? turnoReservado?.especialidadId;
    if (id == null) return null;
    for (final especialidad in catalogo?.especialidades ?? const []) {
      if (especialidad.id == id) return especialidad.nombre;
    }
    return null;
  }

  String? _nombreConsultorioDeCatalogo() {
    final id = turnoReservado?.consultorioId;
    if (id == null) return null;
    for (final consultorio in catalogo?.consultorios ?? const []) {
      if (consultorio.id == id) return consultorio.nombre;
    }
    return null;
  }

  /// «Consultorio `<id>`» con el id del turno de contexto; «Consultorio ?»
  /// solo si no hay ningún id resolución (deep link ya descartado por el
  /// guard del routing).
  String _consultorioFallback() {
    final id = turnoReservado?.consultorioId;
    return id == null ? textosActuales.pacConsultorioDesconocido : textosActuales.pacConsultorioNumero(id);
  }
}

/// Ordena [vistas] según el criterio de la pestaña «Reservas» (web y
/// móvil) en la [direccion] pedida. Devuelve una lista NUEVA (no muta la
/// entrada):
/// - [CriterioOrdenReservas.creacion]: por `id` (identity autoincremental ⇒
///   orden de creación de la reserva).
/// - [CriterioOrdenReservas.fecha]: por fecha de la consulta; a igual
///   fecha desempata el `id` (el cliente no tiene la hora de la franja).
List<VistaReserva> ordenarReservas(
  Iterable<VistaReserva> vistas, {
  required CriterioOrdenReservas criterio,
  required OrdenHistorial direccion,
}) {
  int comparar(VistaReserva a, VistaReserva b) {
    final porId = a.reserva.id.compareTo(b.reserva.id);
    if (criterio == CriterioOrdenReservas.creacion) return porId;
    final porFecha = a.reserva.fecha.compareTo(b.reserva.fecha);
    return porFecha != 0 ? porFecha : porId;
  }

  final signo = direccion == OrdenHistorial.ascendente ? 1 : -1;
  return [...vistas]..sort((a, b) => signo * comparar(a, b));
}

/// Filtra [vistas] en el CLIENTE con los mismos criterios que el backend
/// aplica en `GET /api/reservas` (RF-10): especialidad del médico y rango
/// `desde`/`hasta` INCLUSIVO por parte-date. El campo `orden` del filtro NO
/// se usa acá (ordenar es trabajo de [ordenarReservas]). `null` ⇒ todo.
List<VistaReserva> filtrarReservas(
  Iterable<VistaReserva> vistas,
  FiltroHistorialReservas? filtros,
) {
  if (filtros == null) return [...vistas];
  DateTime? soloFecha(DateTime? valor) =>
      valor == null ? null : DateTime(valor.year, valor.month, valor.day);
  final desde = soloFecha(filtros.desde);
  final hasta = soloFecha(filtros.hasta);
  return [
    for (final vista in vistas)
      if (_cumpleFiltro(vista, filtros.especialidadId, desde, hasta)) vista,
  ];
}

bool _cumpleFiltro(
  VistaReserva vista,
  int? especialidadId,
  DateTime? desde,
  DateTime? hasta,
) {
  if (especialidadId != null) {
    final propia =
        vista.reserva.especialidadId ?? vista.turnoReservado?.especialidadId;
    if (propia != especialidadId) return false;
  }
  final fecha = vista.reserva.fecha;
  final dia = DateTime(fecha.year, fecha.month, fecha.day);
  if (desde != null && dia.isBefore(desde)) return false;
  if (hasta != null && dia.isAfter(hasta)) return false;
  return true;
}

/// Segmentación F4 + mapeo a `VistaReserva` por contexto (§5.2 del plan
/// Móvil 6): pasadas = lo que NO es (RESERVADO ∧ fecha ≥ hoy). Orden COMO
/// LLEGA (el contrato ya ordena) — la segmentación NUNCA reordena: el asc/
/// desc de presentación es de cada vista (el portal aplica su desc; la
/// hoja «Pasadas» confía tal cual).
///
/// La comparación de fecha es la MISMA de ambos `_segmentar` que hoy viven
/// privados (portal M1.4 y VM RF-10): «hoy» es la fecha local SIN hora
/// (medianoche) — una `Reserva` de HOY con RESERVADO queda como «próxima»
/// (fuera), aunque traiga hora; la fecha de ayer (con cualquier hora) ya
/// es «pasada» (dentro). Órdenes mezclados del historial salen EN EL ORDEN
/// EN QUE LLEGAN.
///
/// - [historial]: UNA única lectura del repo (`historialReservasPaciente`
///   sin filtros — §5.1). NO se muta (el helper nunca agrega/quita/ordena
///   sus entradas).
/// - [turnos]/[catalogo]: contexto de nombres (RN-08);
///   sin contexto, cada `VistaReserva` cae a sus fallbacks «`#<id>`»/
///   «`?`» — nada hardcodeado.
/// - Determinista: misma entrada ⇒ misma salida (dos llamadas seguidas
///   devuelven segmentos y nombres idénticos).
List<VistaReserva> pasadasDelHistorial({
  required List<Reserva> historial,
  List<TurnoReservable> turnos = const [],
  CatalogoReserva? catalogo,
}) {
  final hoy = DateTime.now();
  final hoySolo = DateTime(hoy.year, hoy.month, hoy.day);
  final pasadas = <VistaReserva>[];
  for (final reserva in historial) {
    final vencida = reserva.fecha.isBefore(hoySolo);
    if (reserva.estado == EstadoReserva.RESERVADO && !vencida) continue;
    pasadas.add(VistaReserva(reserva, turnos: turnos, catalogo: catalogo));
  }
  return pasadas;
}
