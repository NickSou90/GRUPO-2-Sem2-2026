import '../../domain/models/anuncio.dart';

/// Seeds DEMO del paciente para la fase mock (F3): portados del mockup
/// (`src/turnos.js`) y de los avisos de `src/Novedades/datos.js`. No hay red
/// ni backend; el día de la conexión estos datos desaparecen y entra el repo
/// HTTP a través de la interface congelada — las vistas no tocan este
/// archivo.
///
/// → Consolidación §2.1 (plan Móvil 4): las reservas demo del paciente
///   (MS-74921/74922) dejaron de vivir acá — el `ReservaRepoMock` unificado
///   las re-siembra en `datos_demo_reserva.dart` con los ids int del
///   contrato; el código «MS-74921» queda como formato de presentación
///   (`MS-<id>`) del helper `presentacion_reserva.dart`.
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
