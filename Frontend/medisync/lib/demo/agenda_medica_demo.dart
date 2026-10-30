import '../domain/models/agenda.dart';
import '../domain/models/catalogos.dart';
import '../domain/models/turno.dart' show DiaSemana;
import '../ui/medico/turnos/agenda_medica.dart';

AgendaMedica crearAgendaMedicaDemo({DateTime? hoy}) {
  final inicio = DateUtilsAgenda.inicioSemana(hoy ?? DateTime.now());
  const diasAtencion = [
    DiaSemana.LUNES,
    DiaSemana.MIERCOLES,
    DiaSemana.VIERNES,
  ];
  const medicoId = 90001;
  const franjas = [
    (
      inicio: '09:00',
      fin: '12:00',
      consultorio: 'Consultorio 1',
      horas: ['09:00', '09:30', '10:00', '10:30'],
    ),
    (
      inicio: '14:00',
      fin: '16:00',
      consultorio: 'Consultorio 2',
      horas: ['14:00', '14:30'],
    ),
    (
      inicio: '17:00',
      fin: '18:00',
      consultorio: 'Consultorio 1',
      horas: <String>[],
    ),
  ];
  final turnos = <TurnoSemanal>[
    for (final dia in diasAtencion)
      for (final (indice, franja) in franjas.indexed)
        TurnoSemanal(
          id: 9000 + dia.index * franjas.length + indice,
          medicoId: medicoId,
          diaSemana: dia.name,
          horaInicio: franja.inicio,
          horaFin: franja.fin,
          estado: EstadoTurno.habilitado,
          especialidad: 'Medicina General',
          consultorio: franja.consultorio,
        ),
  ];
  final reservas = <ReservaOrden>[];
  for (var desplazamiento = 0; desplazamiento < 14; desplazamiento++) {
    final fecha = DateTime(
      inicio.year,
      inicio.month,
      inicio.day + desplazamiento,
    );
    if (!diasAtencion.contains(DiaSemana.values[fecha.weekday - 1])) continue;
    for (final (indice, franja) in franjas.indexed) {
      for (final (orden, hora) in franja.horas.indexed) {
        final paciente = reservas.length + 1;
        reservas.add(
          ReservaOrden(
            id: 90000 + paciente,
            turnoId: 9000 + (fecha.weekday - 1) * franjas.length + indice,
            fecha: fecha,
            numero: orden + 1,
            hora: hora,
            paciente: 'Paciente Demo ${paciente.toString().padLeft(2, '0')}',
            especialidad: 'Medicina General',
            consultorio: franja.consultorio,
          ),
        );
      }
    }
  }
  return AgendaMedica(
    medicoId: medicoId,
    esDemostracion: true,
    seleccion: SeleccionAgendaMedica(fecha: inicio),
    turnos: turnos,
    reservas: reservas,
    especialidades: const [
      Especialidad(
        id: 9001,
        nombre: 'Medicina General',
        descripcion: 'Consulta general de demostración.',
        requierePase: false,
      ),
      Especialidad(
        id: 9002,
        nombre: 'Cardiología',
        descripcion: 'Especialidad disponible para probar el pase.',
        requierePase: true,
      ),
      Especialidad(
        id: 9003,
        nombre: 'Dermatología',
        descripcion: 'Especialidad disponible para probar el pase.',
        requierePase: true,
      ),
    ],
  );
}
