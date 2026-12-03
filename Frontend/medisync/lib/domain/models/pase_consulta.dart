import 'catalogos.dart';
import 'url_foto.dart';
import '../../l10n/idioma_app.dart';

/// Cómo queda un pase respecto de la consulta que lo origina: a la misma
/// especialidad de la consulta es una renovación; a otra, una derivación.
enum TipoPase {
  renovacion,
  derivacion;

  String get titulo => switch (this) {
    TipoPase.renovacion => textosActuales.medRenovacion,
    TipoPase.derivacion => textosActuales.medDerivacion,
  };

  static TipoPase para({
    required int especialidadPase,
    required int? especialidadConsulta,
  }) => especialidadPase == especialidadConsulta
      ? TipoPase.renovacion
      : TipoPase.derivacion;

  static TipoPase? desdeJson(Object? valor) => switch (valor) {
    'RENOVACION' => TipoPase.renovacion,
    'DERIVACION' => TipoPase.derivacion,
    _ => null,
  };
}

/// RN-01: vigencia mínima y máxima de un pase, en meses (mismos valores que
/// `OtorgadorDePases` del backend).
const mesesVigenciaMinimaPase = 1;
const mesesVigenciaMaximaPase = 12;

/// Vencimiento de un pase de [meses] de vigencia otorgado el día [desde]: la
/// misma fecha [meses] meses después o, si ese día no existe en el mes de
/// destino, el último día de ese mes (igual que `LocalDate.plusMonths`). La
/// hora de [desde] se descarta.
DateTime vencimientoPorMeses(DateTime desde, int meses) {
  final mes = desde.month + meses;
  final ultimoDia = DateTime(desde.year, mes + 1, 0).day;
  return DateTime(
    desde.year,
    mes,
    desde.day > ultimoDia ? ultimoDia : desde.day,
  );
}

/// Pase que el médico agregó al formulario y todavía no confirmó. El backend
/// calcula el vencimiento con [mesesVigencia]; [vencimiento] es solo para
/// mostrarlo antes de confirmar.
class PaseSolicitado {
  PaseSolicitado({
    required this.especialidad,
    required this.mesesVigencia,
    required this.tipo,
    DateTime? hoy,
  }) : vencimiento = vencimientoPorMeses(hoy ?? DateTime.now(), mesesVigencia);

  final Especialidad especialidad;
  final int mesesVigencia;
  final DateTime vencimiento;
  final TipoPase tipo;

  Map<String, Object?> toJson() => {
    'especialidadId': especialidad.id,
    'mesesVigencia': mesesVigencia,
  };
}

/// «1 mes», «3 meses».
String textoMeses(int meses) => textosActuales.medMesesCantidad(meses);

/// Pase ya otorgado en una consulta (`GET /api/consultas/{id}/pases`).
class PaseDeConsulta {
  const PaseDeConsulta({
    required this.id,
    required this.especialidadId,
    required this.especialidad,
    required this.vencimiento,
    required this.estado,
    required this.tipo,
  });

  final int id;
  final int especialidadId;
  final String especialidad;
  final DateTime vencimiento;

  /// `HABILITADO`, `EN_USO` o `CONSUMIDO`, tal cual el backend.
  final String estado;
  final TipoPase tipo;

  factory PaseDeConsulta.fromJson(Object? json) {
    if (json is! Map) throw _invalido;
    final id = json['id'];
    final especialidad = json['especialidad'];
    final vencimiento = json['fechaVencimiento'];
    final estado = json['estado'];
    final tipo = TipoPase.desdeJson(json['tipo']);
    if (id is! num ||
        especialidad is! Map ||
        especialidad['id'] is! num ||
        especialidad['nombre'] is! String ||
        vencimiento is! String ||
        estado is! String ||
        tipo == null) {
      throw _invalido;
    }
    final fecha = DateTime.tryParse(vencimiento);
    if (fecha == null) throw _invalido;
    return PaseDeConsulta(
      id: id.toInt(),
      especialidadId: (especialidad['id'] as num).toInt(),
      especialidad: especialidad['nombre'] as String,
      vencimiento: DateTime(fecha.year, fecha.month, fecha.day),
      estado: estado,
      tipo: tipo,
    );
  }

  /// Texto del estado para mostrar.
  String get estadoLegible => switch (estado) {
    'HABILITADO' => textosActuales.medPaseHabilitado,
    'EN_USO' => textosActuales.medPaseEnUso,
    'CONSUMIDO' => textosActuales.medPaseConsumido,
    _ => estado,
  };

  static const _invalido = FormatException(
    'El servidor devolvió un pase inválido.',
  );
}

/// Consulta que registró el médico (`GET /api/consultas/realizadas`).
class ConsultaRealizada {
  const ConsultaRealizada({
    required this.consultaId,
    required this.reservaId,
    required this.fecha,
    required this.hora,
    required this.pacienteId,
    required this.nombrePaciente,
    required this.cedulaPaciente,
    required this.especialidadId,
    required this.especialidad,
    required this.urlFotoPaciente,
    required this.motivo,
    required this.diagnostico,
    required this.tratamiento,
    required this.seguimiento,
    required this.otrosDatos,
    required this.cantidadPases,
    required this.admitePases,
  });

  /// Todavía se le pueden agregar pases (hasta [diasParaOtorgarPases] días
  /// después de la consulta).
  final bool admitePases;

  final int consultaId;
  final int reservaId;
  final DateTime fecha;

  /// «09:30»; null si no vino.
  final String? hora;
  final int pacienteId;
  final String nombrePaciente;
  final String cedulaPaciente;
  final int especialidadId;
  final String especialidad;
  final String? urlFotoPaciente;
  final String motivo;
  final String diagnostico;
  final String tratamiento;
  final String seguimiento;
  final String? otrosDatos;
  final int cantidadPases;

  ConsultaRealizada conCantidadPases(int cantidad) => ConsultaRealizada(
    consultaId: consultaId,
    reservaId: reservaId,
    fecha: fecha,
    hora: hora,
    pacienteId: pacienteId,
    nombrePaciente: nombrePaciente,
    cedulaPaciente: cedulaPaciente,
    especialidadId: especialidadId,
    especialidad: especialidad,
    urlFotoPaciente: urlFotoPaciente,
    motivo: motivo,
    diagnostico: diagnostico,
    tratamiento: tratamiento,
    seguimiento: seguimiento,
    otrosDatos: otrosDatos,
    cantidadPases: cantidad,
    admitePases: admitePases,
  );

  factory ConsultaRealizada.fromJson(Object? json) {
    if (json is! Map ||
        json['consultaId'] is! num ||
        json['reservaId'] is! num ||
        json['fecha'] is! String ||
        json['pacienteId'] is! num ||
        json['nombrePaciente'] is! String ||
        json['cedulaPaciente'] is! String ||
        json['especialidadId'] is! num ||
        json['especialidad'] is! String) {
      throw _invalida;
    }
    final fecha = DateTime.tryParse(json['fecha'] as String);
    if (fecha == null) throw _invalida;
    final hora = json['hora'];
    String texto(String clave) {
      final valor = json[clave];
      return valor is String ? valor : '';
    }

    final otros = json['otrosDatos'];
    final cantidad = json['cantidadPases'];
    return ConsultaRealizada(
      consultaId: (json['consultaId'] as num).toInt(),
      reservaId: (json['reservaId'] as num).toInt(),
      fecha: DateTime(fecha.year, fecha.month, fecha.day),
      // «09:30:00» → «09:30»
      hora: hora is String && hora.length >= 5 ? hora.substring(0, 5) : null,
      pacienteId: (json['pacienteId'] as num).toInt(),
      nombrePaciente: json['nombrePaciente'] as String,
      cedulaPaciente: json['cedulaPaciente'] as String,
      especialidadId: (json['especialidadId'] as num).toInt(),
      especialidad: json['especialidad'] as String,
      urlFotoPaciente: urlFotoDe(json['urlFotoPaciente']),
      motivo: texto('motivoConsulta'),
      diagnostico: texto('diagnostico'),
      tratamiento: texto('tratamientoIndicado'),
      seguimiento: texto('instruccionesSeguimiento'),
      otrosDatos: otros is String && otros.trim().isNotEmpty ? otros : null,
      cantidadPases: cantidad is num ? cantidad.toInt() : 0,
      // Lo decide el backend; si no vino, se calcula con la fecha.
      admitePases: json['admitePases'] is bool
          ? json['admitePases'] as bool
          : admitePasesDesde(fecha),
    );
  }

  static const _invalida = FormatException(
    'El servidor devolvió una consulta inválida.',
  );
}

/// Días desde la consulta en los que el médico todavía puede otorgar pases a
/// partir de ella (mismo valor que `OtorgadorDePases` del backend).
const diasParaOtorgarPases = 7;

/// ¿Una consulta del día [fecha] todavía admite pases? [hoy] → hoy real.
bool admitePasesDesde(DateTime fecha, {DateTime? hoy}) {
  final ahora = hoy ?? DateTime.now();
  final limite = DateTime(
    ahora.year,
    ahora.month,
    ahora.day - diasParaOtorgarPases,
  );
  return !DateTime(fecha.year, fecha.month, fecha.day).isBefore(limite);
}

/// «2026-11-02», el formato de fecha de la API.
String fechaIso(DateTime fecha) =>
    '${fecha.year.toString().padLeft(4, '0')}-'
    '${fecha.month.toString().padLeft(2, '0')}-'
    '${fecha.day.toString().padLeft(2, '0')}';
