import '../../l10n/idioma_app.dart';

/// Enfermedades y alergias de un paciente
/// (`GET /api/historia-clinica/pacientes/{id}/antecedentes`).
class AntecedentesPaciente {
  const AntecedentesPaciente({
    this.enfermedades = const [],
    this.alergias = const [],
  });

  factory AntecedentesPaciente.desdeJson(Map<String, dynamic> json) =>
      AntecedentesPaciente(
        enfermedades: _nombres(json['enfermedades']),
        alergias: _nombres(json['alergias']),
      );

  final List<String> enfermedades;
  final List<String> alergias;

  List<String> de(TipoAntecedente tipo) => switch (tipo) {
    TipoAntecedente.enfermedad => enfermedades,
    TipoAntecedente.alergia => alergias,
  };

  static List<String> _nombres(Object? valor) {
    if (valor == null) return const [];
    if (valor is! List) {
      throw const FormatException(
        'El servidor devolvió enfermedades o alergias inválidas.',
      );
    }
    return List.unmodifiable([
      for (final nombre in valor)
        if (nombre is String && nombre.trim().isNotEmpty) nombre.trim(),
    ]);
  }
}

enum TipoAntecedente {
  enfermedad,
  alergia;

  String get titulo => switch (this) {
    TipoAntecedente.enfermedad => textosActuales.medEnfermedades,
    TipoAntecedente.alergia => textosActuales.medAlergias,
  };

  String get singular => switch (this) {
    TipoAntecedente.enfermedad => textosActuales.medEnfermedad,
    TipoAntecedente.alergia => textosActuales.medAlergia,
  };

  String get textoVacio => switch (this) {
    TipoAntecedente.enfermedad => textosActuales.medSinEnfermedades,
    TipoAntecedente.alergia => textosActuales.medSinAlergias,
  };
}

/// Cambios del médico a una lista (enfermedades o alergias) que todavía no se
/// guardaron: se aplican al confirmar la consulta.
class CambiosAntecedentes {
  CambiosAntecedentes();

  final List<String> agregar = [];
  final List<String> quitar = [];

  bool get vacio => agregar.isEmpty && quitar.isEmpty;

  static String clave(String nombre) => nombre.trim().toLowerCase();

  bool estaAgregado(String nombre) =>
      agregar.any((otro) => clave(otro) == clave(nombre));

  bool estaQuitado(String nombre) =>
      quitar.any((otro) => clave(otro) == clave(nombre));

  void limpiar() {
    agregar.clear();
    quitar.clear();
  }

  Map<String, Object?> toJson() => {'agregar': agregar, 'quitar': quitar};

  /// La lista guardada [actuales] con estos cambios aplicados.
  List<String> aplicadoA(List<String> actuales) => [
    for (final nombre in actuales)
      if (!estaQuitado(nombre)) nombre,
    ...agregar,
  ]..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
}
