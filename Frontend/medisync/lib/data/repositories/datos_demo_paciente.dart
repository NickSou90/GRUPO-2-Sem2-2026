import '../../domain/models/anuncio.dart';
import '../../domain/models/reserva_paciente.dart';

/// Seeds DEMO del paciente para la fase mock (F3): portados del mockup
/// (`src/turnos.js`: reservas MS-74921 y MS-74922) y de los avisos de
/// `src/Novedades/datos.js`. No hay red ni backend; el día de la conexión
/// estos datos desaparecen y entra el repo HTTP a través de la interface
/// congelada — las vistas no tocan este archivo.
///
/// → Decisión de sesión demo: NO existe aún una "sesión actual" (el
/// `SesionRepoDemo` ya presente solo simula el login CU 1.1 y
/// `SesionActual`/`TokenProvider` viven en `data/services/`, donde no se
/// toca nada). Para el saludo del portal se usa el paciente demo de acá,
/// con la MISMA semántica que pedirá la CU 1.1: primera palabra del nombre.
/// Cuando la sesión real llegue (plan 1), el VM/routing quien la provea
/// pasa a recibirla por constructor — una línea por vista.

/// Paciente demo del mockup (`turnos.js`: paciente "Romina Oliveira").
const String pacienteDemoId = 'pac-01';
const String pacienteDemoNombre = 'Romina Oliveira';

/// Primera palabra del nombre completo (saludo del portal: "Hola, Romina").
String primeraPalabraDe(String nombre) {
  final palabras = nombre.trim().split(RegExp(r'\s+'));
  return palabras.isEmpty ? nombre : palabras.first;
}

/// Saludo del encabezado del portal con el paciente demo.
String saludoPacienteDemo() =>
    'Hola, ${primeraPalabraDe(pacienteDemoNombre)}';

/// Fecha del primer `DateTime(diaSemana)` con [hora]:minuto posterior a
/// [ahora] (estricto), equivalente a `proximaFechaTurno` del mockup: si hoy
/// mismo Matching ya pasó esa hora, salta a la semana siguiente.
DateTime proximaFecha(DateTime ahora, int diaSemana, int hora, int minuto) {
  final candidato = DateTime(ahora.year, ahora.month, ahora.day, hora, minuto);
  var fecha = candidato;
  while (fecha.weekday != diaSemana || !fecha.isAfter(ahora)) {
    fecha = fecha.add(const Duration(days: 1));
  }
  return fecha;
}

/// Reservas demo del paciente `pacienteDemoId` (F3, `turnos.js`): 2
/// confirmadas del turno semanal de Terapia (`turno-1`, miércoles 10:30):
/// - MS-74921, número 7: próximo miércoles a las 10:30.
/// - MS-74922, número 1: una semana después a las 09:00.
/// Las fechas son RELATIVAS a "hoy" para que las demos siempre muestren
/// consultas futuras; [ahora] es inyectable para los tests.
List<ReservaPaciente> reservasDemoPaciente({DateTime Function()? ahora}) {
  final reloj = ahora ?? DateTime.now;
  final hoy = reloj();
  final proximoMiercoles = proximaFecha(hoy, DateTime.wednesday, 10, 30);
  final unaSemanaDespues = DateTime(
    proximoMiercoles.year,
    proximoMiercoles.month,
    proximoMiercoles.day + 7,
    9,
    0,
  );
  return [
    ReservaPaciente(
      id: 'MS-74921',
      turnoId: 'turno-1',
      pacienteId: pacienteDemoId,
      medico: 'Dr. Orlando Fernández',
      especialidad: 'Terapia',
      consultorio: 'Consultorio 3',
      fecha: proximoMiercoles,
      numero: 7,
    ),
    ReservaPaciente(
      id: 'MS-74922',
      turnoId: 'turno-1',
      pacienteId: pacienteDemoId,
      medico: 'Dr. Orlando Fernández',
      especialidad: 'Terapia',
      consultorio: 'Consultorio 3',
      fecha: unaSemanaDespues,
      numero: 1,
    ),
  ];
}

/// Avisos demo de la institución (F3, `Novedades/datos.js`): el portal los
/// muestra como "2 más recientes" mientras el `NovedadesViewModel`
/// compartido no tenga avisos creados (arranque mock sin gestión de
/// novedades pendiente de conectar). Mismo formato que el modelo real.
///
/// Nota: el modelo `Anuncio` del repo no tiene `categoría`; los datos del
/// portal muestran fecha + título (la categoría del mockup queda para el
/// plan que conecte novedades con backend).
final List<Anuncio> novedadesDemo = [
  Anuncio(
    id: 1,
    titulo: 'Nuevo horario de atención en recepción',
    texto:
        'Desde el lunes 5 de octubre, la recepción de Sede Centro atenderá '
        'de 7:00 a 20:00 h, de lunes a viernes.',
    fechaPublicacion: DateTime(2026, 10, 3),
  ),
  Anuncio(
    id: 2,
    titulo: 'Actualizá tus datos de contacto',
    texto:
        'Mantené tu teléfono y correo electrónico actualizados para recibir '
        'los avisos y recordatorios de tus consultas.',
    fechaPublicacion: DateTime(2026, 10, 1),
  ),
];
