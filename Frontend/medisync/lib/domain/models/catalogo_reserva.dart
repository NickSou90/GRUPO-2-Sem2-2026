// Catálogo de la reserva (CU 2.2) — mudado byte a byte desde
// `lib/data/repositories/datos_demo_reserva.dart` (plan de fase lógica, §M1):
// toda la fuente de datos (mock y, desde M3, el repo HTTP) compone y expone
// este catálogo como modelo de dominio (§6.4 del plan visual).

/// Especialidad con flag de pase (`EspecialidadDTO.requierePase`).
class ReferenciaEspecialidad {
  const ReferenciaEspecialidad({
    required this.id,
    required this.nombre,
    required this.requierePase,
  });
  final int id;
  final String nombre;
  final bool requierePase;
}

/// Consultorio con nombre de presentación («Consultorio N» o ubicación).
class ReferenciaConsultorio {
  const ReferenciaConsultorio({required this.id, required this.nombre});
  final int id;
  final String nombre;
}

/// Catálogo para el dropdown y la resolución de nombres del mock-up V2.
class CatalogoReserva {
  const CatalogoReserva({
    required this.especialidades,
    required this.consultorios,
  });
  final List<ReferenciaEspecialidad> especialidades;
  final List<ReferenciaConsultorio> consultorios;
}
