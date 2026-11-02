import '../../domain/models/reserva_paciente.dart';

/// Seeds DEMO de reservas PASADAS para la solapa "Pasadas" de la hoja
/// "Mis reservas" (RF-10/11, plan móvil 3 §2.3). No hay red ni backend:
/// el día de la conexión estos datos desaparecen y el historial completo
/// entra por el repo HTTP — este archivo es solo del mock.
///
/// → Nota de origen: `datos_demo_paciente.dart` (plan móvil 0) trae solo
///   reservas FUTURAS porque `ReservaRepo` está congelado con el método de
///   lectura que filtra futuras. El historial de pasadas seeds acá, en un
///   archivo NUEVO, para no tocar piezas del plan 0 (anclas del plan).

/// Reservas pasadas demo del paciente demo (`pac-01`, plan móvil 0),
/// relativas al reloj inyectable [ahora] (mismo patrón del plan 0): hace
/// 7 / 30 / 60 días, devueltas DE LA MÁS RECIENTE A LA MÁS ANTIGUA.
List<ReservaPaciente> reservasDemoPasadas({DateTime Function()? ahora}) {
  final reloj = ahora ?? DateTime.now;
  final hoy = reloj();
  DateTime hace({required int dias, int hora = 10, int minuto = 0}) {
    final fecha = hoy.subtract(Duration(days: dias));
    return DateTime(fecha.year, fecha.month, fecha.day, hora, minuto);
  }

  return [
    ReservaPaciente(
      id: 'MS-74170',
      turnoId: 'turno-1',
      pacienteId: 'pac-01',
      medico: 'Dr. Orlando Fernández',
      especialidad: 'Terapia',
      consultorio: 'Consultorio 3',
      // Hace 7 días a las 10:30 (número 6 del turno).
      fecha: hace(dias: 7, hora: 10, minuto: 30),
      numero: 6,
    ),
    ReservaPaciente(
      id: 'MS-73152',
      turnoId: 'turno-oftalm',
      pacienteId: 'pac-01',
      medico: 'Dra. Laura Méndez',
      especialidad: 'Oftalmología',
      consultorio: 'Consultorio 2',
      // Hace 30 días a las 09:00.
      fecha: hace(dias: 30, hora: 9, minuto: 0),
      numero: 2,
    ),
    ReservaPaciente(
      id: 'MS-72980',
      turnoId: 'turno-psico',
      pacienteId: 'pac-01',
      medico: 'Lic. Sofía Castro',
      especialidad: 'Psicología',
      consultorio: 'Consultorio 5',
      // Hace 60 días a las 16:00.
      fecha: hace(dias: 60, hora: 16, minuto: 30),
      numero: 3,
    ),
  ];
}
