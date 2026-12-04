import 'url_foto.dart';
import '../../l10n/fechas.dart' show nombresDias;
import '../../l10n/idioma_app.dart';

// ignore_for_file: constant_identifier_names
//
// Los enums de transporte usan MAYÚSCULAS porque envían nombres EXACTOS del
// backend (DiaSemana, EstadoTurno, TipoSuspension, EstadoReserva) — contrato.
// Modelos de dominio del turno y sus enums de transporte — CONTRATO CONGELADO CU 4.1/4.2.
// Los enums viajan con nombres EXACTOS del backend (sin acentos); las etiquetas
// de presentación (esp-UY, con acentos) se exponen vía `etiqueta`. Mapeo único.
//
// Fuente: `BRIEF_F2_Frontend_CU4.1_CU4.2.md` + records `TurnoDTO`, `AltaTurnoRequest`,
// `DatosFormularioAltaDTO`, `UsuarioDTO`, `EspecialidadDTO`, `ConsultorioDTO` (día 0).

// `DiaSemana` backend: {LUNES, MARTES, MIERCOLES, JUEVES, VIERNES, SABADO, DOMINGO}.
enum DiaSemana {
  LUNES,
  MARTES,
  MIERCOLES,
  JUEVES,
  VIERNES,
  SABADO,
  DOMINGO;

  /// Nombre del día en el idioma activo («Miércoles» / «Wednesday»).
  String get etiqueta => nombresDias[index];

  /// Parsea el nombre EXACTO que viaja en JSON (sin acentos).
  static DiaSemana desdeJson(String valor) {
    for (final dia in values) {
      if (dia.name == valor) {
        return dia;
      }
    }
    throw ArgumentError('DiaSemana no reconocido: $valor');
  }
}

/// `EstadoTurno` backend: {HABILITADO, SUSPENDIDO_TEMPORAL, SUSPENDIDO_PERMANENTE}.
enum EstadoTurno {
  HABILITADO,
  SUSPENDIDO_TEMPORAL,
  SUSPENDIDO_PERMANENTE;

  String get etiqueta => switch (this) {
    EstadoTurno.HABILITADO => textosActuales.domDisponible,
    EstadoTurno.SUSPENDIDO_TEMPORAL => textosActuales.domSuspendidoTemporal,
    EstadoTurno.SUSPENDIDO_PERMANENTE => textosActuales.domSuspendidoPermanente,
  };

  static EstadoTurno desdeJson(String valor) {
    for (final estado in values) {
      if (estado.name == valor) {
        return estado;
      }
    }
    throw ArgumentError('EstadoTurno no reconocido: $valor');
  }
}

/// `TipoSuspension` backend: {TEMPORAL, PERMANENTE}.
enum TipoSuspension {
  TEMPORAL,
  PERMANENTE;

  String get etiqueta => switch (this) {
    TipoSuspension.TEMPORAL => textosActuales.funTemporal,
    TipoSuspension.PERMANENTE => textosActuales.funPermanente,
  };

  static TipoSuspension desdeJson(String valor) {
    for (final tipo in values) {
      if (tipo.name == valor) {
        return tipo;
      }
    }
    throw ArgumentError('TipoSuspension no reconocido: $valor');
  }
}

/// `TurnoDTO` del backend; `cantidadReservas` solo está presente en el
/// listado del médico autenticado.
class Turno {
  const Turno({
    required this.id,
    required this.diaSemana,
    required this.horaInicio,
    required this.horaFin,
    required this.medicoId,
    required this.especialidadId,
    required this.consultorioId,
    required this.capacidadMaxima,
    required this.estado,
    this.horasDisponibles = const [],
    this.cantidadReservas,
  });

  final int id;
  final DiaSemana diaSemana;

  /// `LocalTime` backend, formato HH:mm:ss.
  final String horaInicio;
  final String horaFin;
  final int medicoId;
  final int? especialidadId;
  final int consultorioId;
  final int capacidadMaxima;
  final EstadoTurno estado;

  /// Reservas no canceladas, presente en la respuesta de `GET /api/turnos/mios`.
  final int? cantidadReservas;

  /// `horasDisponibles` del TurnoDTO (backend); vacía si el backend aún no la
  /// manda. Formato «HH:mm:ss».
  final List<String> horasDisponibles;

  /// Presentación «09:00» a partir de «09:00:00» (formato del mock-up).
  String get horaInicioCorta => _horaCorta(horaInicio);

  String get horaFinCorta => _horaCorta(horaFin);

  /// Franja de presentación: «09:00 a 12:00».
  String get franja => textosActuales.domHorarioRango(horaInicioCorta, horaFinCorta);

  /// Horas de la grilla en formato corto «HH:mm», mismo criterio que
  /// `_horaCorta`. Para la presentación del listado del CU 4.2 (en SU rama):
  /// no adelantes su uso en UI.
  List<String> get horasDisponiblesCortas =>
      horasDisponibles.map(_horaCorta).toList(growable: false);

  static String _horaCorta(String completa) {
    final partes = completa.split(':');
    return partes.take(2).join(':');
  }

  factory Turno.fromJson(Map<String, Object?> json) {
    final cantidadReservasJson = json['cantidadReservas'];
    if (cantidadReservasJson != null && cantidadReservasJson is! num) {
      throw const FormatException(
        'La respuesta del servidor contiene una cantidad de reservas inválida.',
      );
    }
    final int? cantidadReservas = cantidadReservasJson is num
        ? cantidadReservasJson.toInt()
        : null;
    return Turno(
      id: (json['id'] as num).toInt(),
      diaSemana: DiaSemana.desdeJson(json['diaSemana']! as String),
      horaInicio: json['horaInicio']! as String,
      horaFin: json['horaFin']! as String,
      medicoId: (json['medicoId'] as num).toInt(),
      especialidadId: json['especialidadId'] == null
          ? null
          : (json['especialidadId'] as num).toInt(),
      consultorioId: (json['consultorioId'] as num).toInt(),
      capacidadMaxima: (json['capacidadMaxima'] as num).toInt(),
      estado: EstadoTurno.desdeJson(json['estado']! as String),
      horasDisponibles:
          (json['horasDisponibles'] as List<Object?>?)?.cast<String>() ??
          const [],
      cantidadReservas: cantidadReservas,
    );
  }

  /// Serialización de alta (`AltaTurnoRequest` del backend).
  ///
  /// Sin `capacidadMaxima` (D-1): el cupo lo calcula el server; el cliente
  /// no lo persiste en el alta.
  Map<String, Object?> toJsonAlta() => {
    'diaSemana': diaSemana.name,
    'horaInicio': horaInicio,
    'horaFin': horaFin,
    'medicoId': medicoId,
    'especialidadId': especialidadId,
    'consultorioId': consultorioId,
  };

  /// Serialización de habilitación (`ModificacionTurnoRequest` del backend).
  Map<String, Object?> toJsonHabilitacion() => {
    'diaSemana': diaSemana.name,
    'horaInicio': horaInicio,
    'horaFin': horaFin,
  };
}

/// Ítem de los catálogos utilizados en la UI (id + texto de presentación).
/// Se llena desde `GET`/`DatosFormularioAltaDTO`; también permite al listado
/// resolver médico y especialidad a partir de sus IDs (el `TurnoDTO` viaja
/// desnormalizado por ID).
class Referencia {
  const Referencia({
    required this.id,
    required this.texto,
    this.especialidadId,
    this.numero,
    this.piso,
    this.ubicacion,
    this.urlFoto,
  });

  final int id;
  final String texto;

  /// Solo en referencias de médicos: URL firmada (dura pocos minutos) de su
  /// foto de perfil; `null` sin foto.
  final String? urlFoto;

  /// Solo en referencias de médicos: habilita la cascada especialidad → médicos.
  final int? especialidadId;
  final int? numero;
  final int? piso;

  /// Solo en referencias de consultorios: descripción opcional (p. ej. «Ala
  /// norte»). Es un detalle secundario; NUNCA reemplaza al nombre.
  final String? ubicacion;
}

/// `DatosFormularioAltaDTO` del backend: especialidades, consultorios y médicos
/// en una sola llamada (paso 1–2 de CU 4.1).
class DatosFormularioAlta {
  const DatosFormularioAlta({
    required this.especialidades,
    required this.consultorios,
    required this.medicos,
  });

  final List<Referencia> especialidades;
  final List<Referencia> consultorios;
  final List<Referencia> medicos;

  factory DatosFormularioAlta.fromJson(Map<String, Object?> json) {
    final especialidades = _listaDe(json, 'especialidades', (e) {
      return Referencia(
        id: (e['id'] as num).toInt(),
        texto: e['nombre']! as String,
      );
    });

    // `ConsultorioDTO(id, numero, piso, ubicacion)`: el texto de presentación
    // es siempre «Consultorio N»; la ubicación (descripción) viaja aparte.
    final consultorios = _listaDe(json, 'consultorios', (c) {
      final ubicacion = (c['ubicacion'] as String?)?.trim();
      final numero = (c['numero'] as num).toInt();
      return Referencia(
        id: (c['id'] as num).toInt(),
        texto: textosActuales.pacConsultorioNumero(numero),
        numero: numero,
        piso: (c['piso'] as num?)?.toInt(),
        ubicacion: ubicacion == null || ubicacion.isEmpty ? null : ubicacion,
      );
    });

    // `UsuarioDTO(id, ..., nombre, apellido, ..., especialidadId)`.
    final medicos = _listaDe(json, 'medicos', (u) {
      return Referencia(
        id: (u['id'] as num).toInt(),
        texto: '${u['nombre'] as String} ${u['apellido'] as String}',
        especialidadId: u['especialidadId'] == null
            ? null
            : (u['especialidadId'] as num).toInt(),
        urlFoto: urlFotoDe(u['urlFotoPerfil']),
      );
    });

    return DatosFormularioAlta(
      especialidades: especialidades,
      consultorios: consultorios,
      medicos: medicos,
    );
  }

  static List<Referencia> _listaDe(
    Map<String, Object?> json,
    String clave,
    Referencia Function(Map<String, Object?>) mapear,
  ) {
    return (json[clave] as List<Object?>)
        .whereType<Map<String, Object?>>()
        .map(mapear)
        .toList();
  }
}
