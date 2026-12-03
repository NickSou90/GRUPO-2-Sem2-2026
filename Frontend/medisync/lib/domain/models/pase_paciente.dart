import '../../l10n/idioma_app.dart';

/// Pase de un paciente tal como lo devuelve `GET /api/pases`
/// (`PasePacienteDTO` del backend).
///
/// El backend calcula [vigente] con la fecha de Montevideo: el pase está
/// HABILITADO y vence hoy o después. Un pase HABILITADO no vigente está
/// vencido (el estado VENCIDO no se guarda en la base).
class PasePaciente {
  const PasePaciente({
    required this.id,
    required this.especialidadId,
    required this.especialidad,
    required this.fechaVencimiento,
    required this.estado,
    required this.vigente,
    this.medico,
  });

  final int id;
  final int especialidadId;

  /// Nombre de la especialidad para la que sirve.
  final String especialidad;

  /// Último día en que se puede usar (fecha sin hora).
  final DateTime fechaVencimiento;

  /// `HABILITADO`, `EN_USO` o `CONSUMIDO` (tal cual el backend).
  final String estado;
  final bool vigente;

  /// Médico que lo otorgó; null si el backend no lo pudo resolver.
  final String? medico;

  static const habilitado = 'HABILITADO';
  static const enUso = 'EN_USO';
  static const consumido = 'CONSUMIDO';

  /// Situación del pase para mostrar al paciente.
  SituacionPase get situacion => switch (estado) {
    enUso => SituacionPase.enUso,
    consumido => SituacionPase.consumido,
    _ => vigente ? SituacionPase.vigente : SituacionPase.vencido,
  };

  /// ¿Sirve para una reserva en [fecha]? Misma regla que el backend al
  /// reservar (RN-02): HABILITADO y vence ese día o después.
  bool sirvePara(DateTime fecha) =>
      estado == habilitado &&
      !_soloFecha(fechaVencimiento).isBefore(_soloFecha(fecha));

  factory PasePaciente.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final especialidad = json['especialidad'];
    final vence = json['fechaVencimiento'];
    final estado = json['estado'];
    if (id is! num ||
        especialidad is! Map<String, dynamic> ||
        especialidad['id'] is! num ||
        especialidad['nombre'] is! String ||
        vence is! String ||
        estado is! String) {
      throw const FormatException('El servidor devolvió un pase inválido.');
    }
    final fecha = DateTime.tryParse(vence);
    if (fecha == null) {
      throw const FormatException('El servidor devolvió un pase inválido.');
    }
    final medico = json['medico'];
    return PasePaciente(
      id: id.toInt(),
      especialidadId: (especialidad['id'] as num).toInt(),
      especialidad: especialidad['nombre'] as String,
      fechaVencimiento: _soloFecha(fecha),
      estado: estado,
      vigente: json['vigente'] == true,
      medico: medico is String && medico.trim().isNotEmpty ? medico : null,
    );
  }
}

/// Cómo está un pase para el paciente.
enum SituacionPase {
  /// Sirve hoy para reservar.
  vigente,

  /// Ya lo usa una reserva activa (vuelve a estar disponible si la cancela).
  enUso,

  /// Pasó su fecha de vencimiento.
  vencido,

  /// Ya se usó en una orden emitida.
  consumido;

  String get etiqueta => switch (this) {
    SituacionPase.vigente => textosActuales.domPaseVigente,
    SituacionPase.enUso => textosActuales.medPaseEnUso,
    SituacionPase.vencido => textosActuales.domPaseVencido,
    SituacionPase.consumido => textosActuales.domPaseUtilizado,
  };

}

/// Resultado de cruzar la especialidad elegida en la reserva con los pases
/// del paciente (aviso del wizard).
enum EstadoPaseReserva {
  /// La especialidad no exige pase.
  noRequiere,

  /// Exige pase, pero no se pudieron leer los pases del paciente.
  requiereSinDatos,

  /// Exige pase y el paciente tiene uno que sirve.
  tienePase,

  /// Exige pase; el paciente tiene uno habilitado que vence antes del día
  /// elegido.
  venceAntes,

  /// Exige pase; el que tiene lo usa otra reserva activa.
  enUso,

  /// Exige pase y el paciente no tiene ninguno que sirva.
  sinPase,
}

/// Aviso de pase para una reserva: [estado] y, si aplica, el pase en que se
/// basa (para mostrar su vencimiento).
class AvisoPase {
  const AvisoPase(this.estado, [this.pase]);
  final EstadoPaseReserva estado;
  final PasePaciente? pase;
}

/// Evalúa si el paciente puede reservar [especialidadId] en [fecha] (o hoy,
/// si todavía no eligió día) con los [pases] que tiene. [pases] null = no se
/// pudieron leer.
AvisoPase evaluarPaseParaReserva({
  required bool requierePase,
  required int especialidadId,
  required List<PasePaciente>? pases,
  required DateTime fecha,
}) {
  if (!requierePase) return const AvisoPase(EstadoPaseReserva.noRequiere);
  if (pases == null) return const AvisoPase(EstadoPaseReserva.requiereSinDatos);
  final deLaEspecialidad = [
    for (final pase in pases)
      if (pase.especialidadId == especialidadId) pase,
  ];
  for (final pase in deLaEspecialidad) {
    if (pase.sirvePara(fecha)) {
      return AvisoPase(EstadoPaseReserva.tienePase, pase);
    }
  }
  // Habilitado pero vence antes del día elegido (sigue vigente hoy).
  for (final pase in deLaEspecialidad) {
    if (pase.estado == PasePaciente.habilitado && pase.vigente) {
      return AvisoPase(EstadoPaseReserva.venceAntes, pase);
    }
  }
  for (final pase in deLaEspecialidad) {
    if (pase.estado == PasePaciente.enUso) {
      return AvisoPase(EstadoPaseReserva.enUso, pase);
    }
  }
  return const AvisoPase(EstadoPaseReserva.sinPase);
}

/// Cantidad de pases que hoy sirven para reservar (indicador «Pases vigentes»
/// del inicio); null si los pases no se pudieron leer.
int? cantidadPasesVigentes(List<PasePaciente>? pases) =>
    pases?.where((pase) => pase.situacion == SituacionPase.vigente).length;

/// Días de anticipación con que el inicio avisa que un pase está por vencer.
const diasAvisoVencimientoPase = 7;

/// Pases vigentes que vencen dentro de [dias] días contando [hoy] (el que
/// vence antes primero), para el aviso del inicio.
List<PasePaciente> pasesPorVencer(
  List<PasePaciente>? pases, {
  required DateTime hoy,
  int dias = diasAvisoVencimientoPase,
}) {
  final desde = _soloFecha(hoy);
  final limite = desde.add(Duration(days: dias));
  return [
    for (final pase in pases ?? const <PasePaciente>[])
      if (pase.situacion == SituacionPase.vigente &&
          !pase.fechaVencimiento.isAfter(limite))
        pase,
  ]..sort((a, b) => a.fechaVencimiento.compareTo(b.fechaVencimiento));
}

/// Días que le quedan a [pase] contando [hoy] (0 = vence hoy).
int diasParaVencer(PasePaciente pase, DateTime hoy) =>
    pase.fechaVencimiento.difference(_soloFecha(hoy)).inDays;

DateTime _soloFecha(DateTime fecha) =>
    DateTime(fecha.year, fecha.month, fecha.day);
