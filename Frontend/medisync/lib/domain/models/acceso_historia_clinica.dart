// Registro de accesos a la historia clínica (V19, `AccesoHistoriaClinicaDTO`
// de `GET /api/historia-clinica/accesos` y `/mia/accesos`): quién abrió la
// historia, los antecedentes o una consulta de un paciente, y si se le negó.
import 'package:flutter/foundation.dart';

import 'catalogos.dart';
import '../../l10n/idioma_app.dart';

/// Qué se leyó (transporte en mayúsculas, igual que el backend).
enum RecursoHistoriaClinica {
  historia('HISTORIA'),
  antecedentes('ANTECEDENTES'),
  consulta('CONSULTA');

  const RecursoHistoriaClinica(this.transporte);

  final String transporte;

  static RecursoHistoriaClinica? desdeTransporte(Object? valor) {
    for (final recurso in values) {
      if (recurso.transporte == valor) return recurso;
    }
    return null;
  }
}

@immutable
class AccesoHistoriaClinica {
  const AccesoHistoriaClinica({
    required this.id,
    required this.fecha,
    required this.usuarioId,
    required this.recurso,
    required this.permitido,
    this.usuarioNombre,
    this.perfil,
    this.pacienteId,
    this.pacienteNombre,
    this.pacienteCi,
    this.consultaId,
  });

  final int id;

  /// En hora local.
  final DateTime fecha;
  final int usuarioId;

  /// `null` si el usuario ya fue borrado.
  final String? usuarioNombre;
  final Perfil? perfil;

  /// `null` solo cuando se pidió una consulta que no existe.
  final int? pacienteId;
  final String? pacienteNombre;
  final String? pacienteCi;
  final RecursoHistoriaClinica recurso;

  /// Solo con [RecursoHistoriaClinica.consulta].
  final int? consultaId;

  /// `false` si el sistema negó la lectura.
  final bool permitido;

  /// Quién leyó, o un texto que lo identifica si ya no existe.
  String get lector =>
      usuarioNombre ?? textosActuales.accesoUsuarioEliminado(usuarioId);

  /// Qué se leyó: «Historia clínica», «Enfermedades y alergias» o
  /// «Consulta n.º 7».
  String get descripcionRecurso => switch (recurso) {
    RecursoHistoriaClinica.historia => textosActuales.accesoRecursoHistoria,
    RecursoHistoriaClinica.antecedentes =>
      textosActuales.accesoRecursoAntecedentes,
    RecursoHistoriaClinica.consulta => textosActuales.accesoRecursoConsulta(
      consultaId ?? 0,
    ),
  };

  factory AccesoHistoriaClinica.fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final fecha = json['fecha'];
    final usuarioId = json['usuarioId'];
    final recurso = RecursoHistoriaClinica.desdeTransporte(json['recurso']);
    final permitido = json['permitido'];
    final fechaParseada = fecha is String ? DateTime.tryParse(fecha) : null;
    if (id is! num ||
        fechaParseada == null ||
        usuarioId is! num ||
        recurso == null ||
        permitido is! bool) {
      throw const FormatException(
        'El servidor devolvió un acceso a la historia clínica inválido.',
      );
    }
    return AccesoHistoriaClinica(
      id: id.toInt(),
      fecha: fechaParseada.toLocal(),
      usuarioId: usuarioId.toInt(),
      usuarioNombre: _texto(json['usuarioNombre']),
      perfil: _perfil(json['perfil']),
      pacienteId: _entero(json['pacienteId']),
      pacienteNombre: _texto(json['pacienteNombre']),
      pacienteCi: _texto(json['pacienteCi']),
      recurso: recurso,
      consultaId: _entero(json['consultaId']),
      permitido: permitido,
    );
  }

  static String? _texto(Object? valor) =>
      valor is String && valor.trim().isNotEmpty ? valor : null;

  static int? _entero(Object? valor) => valor is num ? valor.toInt() : null;

  static Perfil? _perfil(Object? valor) {
    if (valor is! String) return null;
    for (final perfil in Perfil.values) {
      if (perfil.name.toUpperCase() == valor.toUpperCase()) return perfil;
    }
    return null;
  }
}

/// Una página de accesos (lo más reciente primero).
class PaginaAccesosHistoriaClinica {
  const PaginaAccesosHistoriaClinica({
    required this.accesos,
    required this.total,
  });

  final List<AccesoHistoriaClinica> accesos;

  /// Cantidad total de accesos que cumplen el filtro.
  final int total;
}

/// Filtros del administrador. Los campos en `null` (o la cédula vacía) no se
/// aplican.
@immutable
class FiltroAccesosHistoriaClinica {
  const FiltroAccesosHistoriaClinica({
    this.cedula = '',
    this.permitido,
    this.desde,
    this.hasta,
  });

  /// Cédula del paciente, solo dígitos.
  final String cedula;

  /// `true` permitidos, `false` denegados.
  final bool? permitido;
  final DateTime? desde;
  final DateTime? hasta;

  bool get vacio =>
      cedula.isEmpty && permitido == null && desde == null && hasta == null;

  FiltroAccesosHistoriaClinica copiar({
    String? cedula,
    bool? Function()? permitido,
    DateTime? Function()? desde,
    DateTime? Function()? hasta,
  }) => FiltroAccesosHistoriaClinica(
    cedula: cedula ?? this.cedula,
    permitido: permitido == null ? this.permitido : permitido(),
    desde: desde == null ? this.desde : desde(),
    hasta: hasta == null ? this.hasta : hasta(),
  );

  @override
  bool operator ==(Object other) =>
      other is FiltroAccesosHistoriaClinica &&
      other.cedula == cedula &&
      other.permitido == permitido &&
      other.desde == desde &&
      other.hasta == hasta;

  @override
  int get hashCode => Object.hash(cedula, permitido, desde, hasta);
}
