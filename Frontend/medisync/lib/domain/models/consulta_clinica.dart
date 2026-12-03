import 'url_foto.dart';
import '../../l10n/idioma_app.dart';

/// Consulta médica realizada del paciente (RF-12/RF-13, plan móvil 3 §4.1):
/// registro written-side del médico (CU 3.5.1) visto desde la Historia
/// Clínica móvil. Los 4 campos clínicos son OPCIONALES (pueden venir null
/// o vacíos del backend): la tarjeta del mockup muestra los ítems
/// condicionalmente y oculta el colapsable si ninguno trae contenido.
///
/// Inmutable y sin lógica, siguiendo el estilo de los modelos del repo.
class ConsultaClinica {
  const ConsultaClinica({
    required this.id,
    required this.pacienteId,
    required this.medico,
    required this.especialidad,
    required this.fecha,
    this.motivo,
    this.diagnostico,
    this.tratamiento,
    this.instrucciones,
    this.otrosDatos,
    this.traeHora = true,
    this.urlFotoMedico,
  });

  /// URL firmada (dura pocos minutos) de la foto del médico; `null` sin foto
  /// (se muestran sus iniciales).
  final String? urlFotoMedico;

  /// Identificador de la consulta (p. ej. "cons-01").
  final String id;

  /// Paciente dueño de la consulta (filtra el repo: solo las suyas).
  final String pacienteId;

  /// Nombre visible del médico que la registró.
  final String medico;

  final String especialidad;

  /// Fecha y hora de la consulta realizada.
  final DateTime fecha;

  /// "Motivo de la consulta" (null o vacío → ítem oculto en el detalle).
  final String? motivo;

  /// "Diagnóstico" (null o vacío → ítem oculto en el detalle).
  final String? diagnostico;

  /// "Tratamiento indicado" (null o vacío → ítem oculto en el detalle).
  final String? tratamiento;

  /// "Instrucciones de seguimiento" (null o vacío → ítem oculto en el detalle).
  final String? instrucciones;

  /// "Otros datos u observaciones": el campo opcional del formulario de la
  /// consulta (null o vacío → ítem oculto en el detalle). Solo lo trae el
  /// detalle (RF-13).
  final String? otrosDatos;

  /// ¿La [fecha] trae HORA REAL de la consulta? (plan Móvil 7 §5.2).
  ///
  /// El backend de RF-12/RF-13 envía `LocalDate` («yyyy-MM-dd», part-date
  /// con la SENTINEL 00:00:00): con `false` la tarjeta etiqueta «Fecha» y
  /// muestra SOLO la fecha — **jamás «00:00 h»** (mostrar la sentinel como
  /// hora sería INVENTAR un dato). El mock/demo
  /// trae hora real → default `true` («Fecha y Hora» + hora completa, el
  /// mockup intacto); los seeds del demo NO cambian nada.
  final bool traeHora;

  /// true si al menos un campo clínico trae contenido: la tarjeta muestra
  /// el colapsable "Ver detalles clínicos" (mockup: `tieneCamposCompletos`).
  bool get tieneDetallesClinicos {
    final campos = [
      motivo,
      diagnostico,
      tratamiento,
      instrucciones,
      otrosDatos,
    ];
    return campos.any((campo) => campo != null && campo.trim().isNotEmpty);
  }

  /// Parse tolerante del JSON futuro (`consultas.js` del mockup / DTO del
  /// backend): las claves de texto toleran null y valores vacíos — todos
  /// los campos clínicos son opcionales — y los ids caen a texto vacío si
  /// el servidor no los manda (la UI nunca presenta la palabra "null").
  ///
  /// Falla con `ArgumentError` solo cuando falta el núcleo de la tarjeta
  /// (id o fecha parseable), igual que `Sesion.desdeJson` con las claves
  /// esenciales de la sesión.
  static ConsultaClinica desdeJson(Map<String, Object?> json) {
    final id = json['id'] as String? ?? '';
    final fechaCruda = json['fechaISO'] ?? json['fecha'];
    final fecha =
        fechaCruda is DateTime
            ? fechaCruda
            : DateTime.tryParse(fechaCruda?.toString() ?? '');
    if (id.isEmpty || fecha == null) {
      throw ArgumentError(
        'La consulta recibida no trae id o fecha válida (RF-12).',
      );
    }
    String? campoClinico(String clave) {
      final valor = json[clave]?.toString().trim();
      return valor == null || valor.isEmpty ? null : valor;
    }

    return ConsultaClinica(
      id: id,
      pacienteId: json['pacienteId'] as String? ?? '',
      medico:
          (json['medicoNombre'] ?? json['medico'] ?? textosActuales.rolMedico).toString(),
      especialidad: (json['especialidad'] ?? textosActuales.domConsultaMedica).toString(),
      fecha: fecha,
      motivo: campoClinico('motivo'),
      diagnostico: campoClinico('diagnostico'),
      tratamiento: campoClinico('tratamiento'),
      instrucciones: campoClinico('instrucciones'),
      otrosDatos: campoClinico('otrosDatos'),
      // Tolerante (§5.2 M1): si el JSON manda el flag lo respeta; si no,
      // hora real (default demo). El mapeo HTTP usa las fábricas de
      // abajo, que lo setean SIEMPRE `false`.
      traeHora: json['traeHora'] is bool ? json['traeHora'] as bool : true,
    );
  }

  // — Mapeo DTO → modelo (plan Móvil 7 §5.2, RF-12/RF-13) —
  //
  // Shape REAL del backend (leído 04/11, fichas F1):
  //   ConsultaResumenDTO(Long id, LocalDate fecha, String nombreMedico,
  //                      String especialidad, String diagnostico)
  //   ConsultaDetalleDTO(Long id, Long reservaId, LocalDate fecha,
  //                      ReservaDetalleDTO.MedicoResumen medico,
  //                      EspecialidadDTO especialidad, String motivoConsulta,
  //                      String diagnostico, String tratamientoIndicado,
  //                      String instruccionesSeguimiento, String otrosDatos)
  //   MedicoResumen(Long id, String nombre, String apellido)
  //   EspecialidadDTO(Long id, String nombre, String descripcion,
  //                   boolean requierePase)
  // Jackson serializa los componentes camelCase tal cual → las claves del
  // JSON coinciden con los nombres de arriba.

  /// Mapeo del RENGLÓN del listado (RF-12 `GET /api/historia-clinica/mia`
  /// → `ConsultaResumenDTO`, plan Móvil 7 §5.2):
  ///
  /// - `id`: Long (num/String tolerado) → `String` (`toString()`, la UI
  ///   nunca lo inventa).
  /// - `fecha`: LocalDate («yyyy-MM-dd») → `DateTime` local de medianoche
  ///   (sentinel 00:00) con **`traeHora: false`** — la tarjeta etiqueta
  ///   «Fecha» y jamás muestra «00:00 h» (§5.2; no se inventa la hora).
  /// - `nombreMedico` → `medico` y `especialidad` → `especialidad`
  ///   (RESUELTOS por el backend — cero contexto turnos/catálogo); null o
  ///   vacío cae a los mismos defaults del `desdeJson` vigente («Médico» /
  ///   «Consulta Médica»).
  /// - `diagnostico` tolerante a null/vacío ((trim) → null — mismo
  ///   criterio `campoClinico` del parse del mockup).
  /// - `motivo/tratamiento/instrucciones` quedan NULL SIEMPRE: el resumen
  ///   NO los trae — los datos clínicos completos se resuelven SOLO con
  ///   [desdeConsultaDetalleDto] (RF-13): el swap no inventa.
  /// - `pacienteId`: '' (el DTO NO lo trae; nadie lo lee del listado —
  ///   paridad con la identidad demo del mock, §5.2).
  ///
  /// Falla con `ArgumentError` si falta el núcleo (id o fecha parseable),
  /// igual criterio que `desdeJson`.
  static ConsultaClinica desdeConsultaResumenDto(Map<String, Object?> json) {
    final id = _idDelDto(json['id']);
    final fecha = _fechaLocalDate(json['fecha']);
    if (id.isEmpty || fecha == null) {
      throw ArgumentError(
        'La consulta RF-12 recibida no trae id (Long) o fecha (LocalDate) '
        'válida.',
      );
    }
    String? campoClinico(Object? valor) {
      final texto = valor?.toString().trim();
      return texto == null || texto.isEmpty ? null : texto;
    }

    return ConsultaClinica(
      id: id,
      pacienteId: '', // §5.2: el DTO no lo trae; nadie lo lee del listado.
      medico:
          campoClinico(json['nombreMedico']) ??
          campoClinico(json['medico']) ??
          textosActuales.rolMedico, // mismo fallback del `desdeJson` vigente.
      especialidad:
          campoClinico(json['especialidad']) ?? textosActuales.domConsultaMedica,
      fecha: fecha,
      diagnostico: campoClinico(json['diagnostico']),
      // El resumen RF-12 NO trae los otros clínicos (vienen del RF-13):
      // null SIEMPRE — no inventar.
      traeHora: false,
      urlFotoMedico: urlFotoDe(json['urlFotoMedico']),
    );
  }

  /// Mapeo del DETALLE clínico completo (RF-13
  /// `GET /api/consultas/{id}` → `ConsultaDetalleDTO`, plan Móvil 7 §5.2):
  /// lo mismo que [desdeConsultaResumenDto] (núcleo + `traeHora: false`
  /// SIEMPRE — la fecha es LocalDate) más los 3 campos clínicos COMPLETOS,
  /// campo-a-campo:
  ///
  /// - `motivoConsulta` → `motivo`; `tratamientoIndicado` → `tratamiento`;
  ///   `instruccionesSeguimiento` → `instrucciones` (tolerantes a
  ///   null/vacío, igual que arriba).
  /// - `medico`: shape NESTED del backend (`MedicoResumen{id, nombre,
  ///   apellido}`) → «nombre apellido» respetado (un solo espacio; cada
  ///   parte tolerante a null/vacío); shape PLANO tolerado (String
  ///   directa); nada → «Médico».
  /// - `especialidad`: shape nested (`EspecialidadDTO{…, nombre, …}`) →
  ///   `nombre`; plano tolerado; nada → «Consulta Médica».
  /// - `otrosDatos` → `otrosDatos` (las observaciones opcionales del
  ///   formulario; tolerante a null/vacío).
  /// - `reservaId`: NO mapea (fuera del modelo).
  static ConsultaClinica desdeConsultaDetalleDto(Map<String, Object?> json) {
    final id = _idDelDto(json['id']);
    final fecha = _fechaLocalDate(json['fecha']);
    if (id.isEmpty || fecha == null) {
      throw ArgumentError(
        'El detalle RF-13 recibido no trae id (Long) o fecha (LocalDate) '
        'válida.',
      );
    }
    String? campoClinico(Object? valor) {
      final texto = valor?.toString().trim();
      return texto == null || texto.isEmpty ? null : texto;
    }

    // Médico: nested (`{nombre, apellido}`) o plano (String) — tolerante
    // a faltar cualquier parte sin inventar (§5.2).
    String? medicoVisible() {
      final directo = campoClinico(json['medicoNombre']);
      if (directo != null) return directo;
      final medicoDto = json['medico'];
      if (medicoDto is Map<String, Object?>) {
        // MedicoResumen{id, nombre, apellido} → «nombre apellido»
        // (un espacio; cada parte tolerante, sin inventar nada).
        final nombre = campoClinico(medicoDto['nombre']);
        final apellido = campoClinico(medicoDto['apellido']);
        return switch ((nombre, apellido)) {
          (final n?, final a?) => '$n $a',
          (final n?, null) => n,
          (null, final a?) => a,
          (null, null) => null,
        };
      }
      return campoClinico(medicoDto); // shape plano (String) tolerado
    }
    // Especialidad: nested (`{nombre}`) o plano.
    var especialidad = campoClinico(
      json['especialidad'] is Map<String, Object?>
          ? (json['especialidad'] as Map<String, Object?>)['nombre']
          : json['especialidad'],
    );

    return ConsultaClinica(
      id: id,
      pacienteId: '', // §5.2: nadie lo lee (listado ni detalle).
      medico: medicoVisible() ?? textosActuales.rolMedico,
      especialidad: especialidad ?? textosActuales.domConsultaMedica,
      fecha: fecha,
      motivo: campoClinico(json['motivoConsulta']),
      diagnostico: campoClinico(json['diagnostico']),
      tratamiento: campoClinico(json['tratamientoIndicado']),
      instrucciones: campoClinico(json['instruccionesSeguimiento']),
      otrosDatos: campoClinico(json['otrosDatos']),
      // reservaId NO se mapea: fuera del modelo.
      traeHora: false,
      urlFotoMedico: json['medico'] is Map<String, Object?>
          ? urlFotoDe((json['medico'] as Map<String, Object?>)['urlFoto'])
          : null,
    );
  }

  /// Id del DTO tolerante al formato numérico (Long del JSON → String tal cual —
  /// `.toString()`; el mock mostraba «cons-01», en HTTP es el id numérico
  /// — la UI jamás lo inventa).
  static String _idDelDto(Object? valor) => valor?.toString() ?? '';

  /// Fecha `LocalDate` («yyyy-MM-dd») → DateTime local de medianoche
  /// (sentinel 00:00:00 de la fecha). null si no viene o no parsea.
  static DateTime? _fechaLocalDate(Object? valor) =>
      valor == null ? null : DateTime.tryParse(valor.toString());
}
