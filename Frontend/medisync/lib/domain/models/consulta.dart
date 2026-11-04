/// Consulta médica registrada en la historia clínica (RF-16, CU 5.1).
class Consulta {
  const Consulta({
    required this.id,
    required this.pacienteId,
    required this.medicoId,
    required this.especialidadId,
    required this.fecha,
    required this.motivoConsulta,
    required this.diagnostico,
    required this.tratamientoIndicado,
    required this.instruccionesSeguimiento,
    this.otrosDatos,
    this.realizada = true,
  });

  final int id;
  final int pacienteId;
  final int medicoId;
  final int especialidadId;
  final String fecha;
  final String motivoConsulta;
  final String diagnostico;
  final String tratamientoIndicado;
  final String instruccionesSeguimiento;
  final String? otrosDatos;
  final bool realizada;

  factory Consulta.fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final pacienteId = json['pacienteId'];
    final medicoId = json['medicoId'];
    final especialidadId = json['especialidadId'];
    final fecha = json['fecha'];
    final motivoConsulta = json['motivoConsulta'];
    final diagnostico = json['diagnostico'];
    final tratamientoIndicado = json['tratamientoIndicado'];
    final instruccionesSeguimiento = json['instruccionesSeguimiento'];
    final otrosDatos = json['otrosDatos'];
    final realizada = json['realizada'];

    if (id is! num ||
        pacienteId is! num ||
        medicoId is! num ||
        especialidadId is! num ||
        fecha is! String ||
        motivoConsulta is! String ||
        diagnostico is! String ||
        tratamientoIndicado is! String ||
        instruccionesSeguimiento is! String) {
      throw const FormatException(
        'La respuesta del servidor contiene una consulta inválida.',
      );
    }

    return Consulta(
      id: id.toInt(),
      pacienteId: pacienteId.toInt(),
      medicoId: medicoId.toInt(),
      especialidadId: especialidadId.toInt(),
      fecha: fecha,
      motivoConsulta: motivoConsulta,
      diagnostico: diagnostico,
      tratamientoIndicado: tratamientoIndicado,
      instruccionesSeguimiento: instruccionesSeguimiento,
      otrosDatos: otrosDatos as String?,
      realizada: realizada as bool? ?? true,
    );
  }
}

