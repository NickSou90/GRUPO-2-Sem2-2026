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
  });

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

  /// true si al menos un campo clínico trae contenido: la tarjeta muestra
  /// el colapsable "Ver detalles clínicos" (mockup: `tieneCamposCompletos`).
  bool get tieneDetallesClinicos {
    final campos = [motivo, diagnostico, tratamiento, instrucciones];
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
          (json['medicoNombre'] ?? json['medico'] ?? 'Médico').toString(),
      especialidad: (json['especialidad'] ?? 'Consulta Médica').toString(),
      fecha: fecha,
      motivo: campoClinico('motivo'),
      diagnostico: campoClinico('diagnostico'),
      tratamiento: campoClinico('tratamiento'),
      instrucciones: campoClinico('instrucciones'),
    );
  }
}
