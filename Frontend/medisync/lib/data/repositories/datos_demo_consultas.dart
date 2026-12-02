import '../../domain/models/consulta_clinica.dart';

/// Seeds DEMO de consultas realizadas para la fase mock (F2, plan móvil 3
/// §4.1): las 3 consultas del paciente demo de `consultas.js` (CU 5.1),
/// portadas con su texto literal (motivo / diagnóstico / tratamiento /
/// instrucciones). No hay red ni backend; el día de la conexión estos
/// datos desaparecen y entra el repo HTTP por la interface congelada
/// `ConsultasRepo` — las vistas y ViewModels no tocan este archivo.
///
/// Fechas: el mockup trae fechaISO fijas (09/2026, 08/2026, 07/2026); acá
/// se REMAPEAN a fechas PASADAS recientes relativas al "hoy" del reloj
/// inyectable ([ahora]) para que la recorrida se sienta viva (§5), igual
/// que hacen las reservas de `datos_demo_paciente.dart`, y las demos
/// nunca muestran consultas del futuro. El orden queda naturalmente
/// desc (la cons-01 es siempre la más reciente).

/// Paciente demo dueño de las semillas (mismo id de `turnos.js`/plan 0).
const String _pacienteDemoId = 'pac-01';

/// Mensaje de la notificación pendiente demo (F2, `registrarConsultaMedica`
/// genera un aviso con este formato cuando el médico registra datos).
const String mensajeNotificacionDemo =
    'Dr. Orlando Fernández (Terapia) ha registrado los datos y resultados de tu '
    'consulta médica. Ya puedes consultar el diagnóstico, tratamiento e '
    'instrucciones en tu historia clínica.';

/// Días hacia atrás, por semilla, remapeados desde las fechaISO del mockup.
/// La más reciente queda a 7 días de hoy y las siguientes escalan a un
/// intervalo fijo de 14 días (7, 21, 35) conservando la hora del mock.
const List<int> diasAtrasConsultasDemo = [7, 21, 35];

/// Texto de las 3 consultas demo (F2), en orden de recencia (más reciente
/// primero). Cada fila es: fecha/hora original, médico, especialidad y los
/// 4 campos clínicos — todos los campos presentes para que el colapsable
/// del mockup muestre los 4 ítems.
final List<ConsultaClinica> _consultasDemoFijas = [
  ConsultaClinica(
    id: 'cons-01',
    pacienteId: _pacienteDemoId,
    medico: 'Dr. Orlando Fernández',
    especialidad: 'Terapia',
    fecha: DateTime(2026, 9, 24, 10, 30),
    motivo:
        'Consulta de seguimiento de bienestar general y calidad del descanso.',
    diagnostico:
        'Evolución favorable, reducción significativa de niveles de estrés y '
        'mejoría en conciliación del sueño.',
    tratamiento:
        'Continuar con pautas de higiene de sueño y ejercicios de '
        'respiración diafragmática.',
    instrucciones:
        'Mantener registro diario de horas de sueño. Próximo control '
        'programado en 30 días.',
  ),
  ConsultaClinica(
    id: 'cons-02',
    pacienteId: _pacienteDemoId,
    medico: 'Dra. Laura Méndez',
    especialidad: 'Oftalmología',
    fecha: DateTime(2026, 8, 12, 9, 0),
    motivo:
        'Control de visión por molestias y fatiga al trabajar frente a '
        'pantallas.',
    diagnostico: 'Fatiga visual digital con leve vicio de refracción astigmático.',
    tratamiento:
        'Uso de lentes con filtro antirreflejo y luz azul durante jornada '
        'laboral; lágrimas artificiales cada 6 horas.',
    instrucciones:
        'Aplicar regla 20-20-20 de descanso visual. Control anual o antes si '
        'reaparece cefalea.',
  ),
  ConsultaClinica(
    id: 'cons-03',
    pacienteId: _pacienteDemoId,
    medico: 'Lic. Sofía Castro',
    especialidad: 'Psicología',
    fecha: DateTime(2026, 7, 3, 16, 0),
    motivo:
        'Primera consulta de orientación por situaciones de sobrecarga y '
        'estrés.',
    diagnostico: 'Respuesta adaptativa de estrés con tensión psicofísica.',
    tratamiento:
        'Psicoterapia cognitivo-conductual con foco en asertividad y '
        'distribución de tareas.',
    instrucciones:
        'Sesiones de seguimiento quincenales. Practicar ejercicios de '
        'autorregistro emocional.',
  ),
];

/// Las 3 consultas demo del paciente demo con fechas PASADAS recientes
/// relativas a [ahora] (7 / 21 / 35 días atrás, mismo horario del mockup).
List<ConsultaClinica> consultasDemo({DateTime Function()? ahora}) {
  final reloj = ahora ?? DateTime.now;
  final hoy = reloj();
  return [
    for (final (indice, consulta) in _consultasDemoFijas.indexed)
      ConsultaClinica(
        id: consulta.id,
        pacienteId: consulta.pacienteId,
        medico: consulta.medico,
        especialidad: consulta.especialidad,
        // Misma hora/minuto que el seed original, desplazada hacia atrás.
        fecha: (() {
          final base = hoy.subtract(
            Duration(days: diasAtrasConsultasDemo[indice]),
          );
          return DateTime(
            base.year,
            base.month,
            base.day,
            consulta.fecha.hour,
            consulta.fecha.minute,
          );
        })(),
        motivo: consulta.motivo,
        diagnostico: consulta.diagnostico,
        tratamiento: consulta.tratamiento,
        instrucciones: consulta.instrucciones,
        otrosDatos: consulta.otrosDatos,
      ),
  ];
}
