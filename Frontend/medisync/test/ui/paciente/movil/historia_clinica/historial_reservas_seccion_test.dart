// Widget tests de la sección «Historial de reservas» de la tab «Historia»
// (RF-10, plan Móvil 6 §6 M3): mount con loader OK (encabezado + badge
// contador + badge del ESTADO REAL por fila), filtros de la barra
// reutilizada (1 consulta con los parámetros; limpiar por barra y por
// vacío SIN consulta extra), loader cargando (placeholder visible sin
// HTTP de más), loader error (banner + Reintentar), pantalla completa con
// las consultas INTACTAS arriba + sección coexistente abajo y ronda sin
// overflow a 320px.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/data/repositories/consultas_repo.dart';
import 'package:medisync/data/repositories/reserva_repo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/catalogo_reserva.dart';
import 'package:medisync/domain/models/consulta_clinica.dart';
import 'package:medisync/domain/models/catalogos.dart';
import 'package:medisync/domain/models/filtro_historia_clinica.dart';
import 'package:medisync/domain/models/disponibilidad.dart';
import 'package:medisync/domain/models/filtro_historial.dart';
import 'package:medisync/domain/models/reserva.dart';
import 'package:medisync/domain/models/turno.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/movil/presentacion_reserva.dart';
import 'package:medisync/ui/paciente/movil/componentes/tarjeta_consulta.dart';
import 'package:medisync/ui/paciente/movil/inicio/filtros_pasadas.dart';
import 'package:medisync/ui/paciente/movil/historia_clinica/historia_clinica_movil_view.dart';
import 'package:medisync/ui/paciente/movil/historia_clinica/historial_reservas_seccion.dart';

/// Fechas lejanas al reloj del test (202x/2030) — estados variados.
final pasadaLejana = DateTime(2020, 5, 10, 9, 0);
final pasadaCercana = DateTime(2021, 3, 2, 14, 30);
final fechaFutura = DateTime(2030, 2, 20, 8, 0);

/// Contexto de NOMBRES por turnoId (regla 1 AGENTS.md): turno 1 →
/// Terapia/Consultorio 3; turno 99 → Cardiología/Consultorio 5.
const turnoTerapia = TurnoReservable(
  id: 1,
  medicoId: 1,
  especialidadId: 1,
  consultorioId: 3,
  diaSemana: DiaSemana.MIERCOLES,
  horaInicio: '09:00:00',
  horaFin: '12:00:00',
  estado: EstadoTurno.HABILITADO,
  capacidadMaxima: 12,
  nombreMedico: 'Dr. Orlando Fernández',
  nombreEspecialidad: 'Terapia',
  nombreConsultorio: 'Consultorio 3',
);

const turnoCardio = TurnoReservable(
  id: 99,
  medicoId: 9,
  especialidadId: 3,
  consultorioId: 5,
  diaSemana: DiaSemana.MIERCOLES,
  horaInicio: '14:00:00',
  horaFin: '17:00:00',
  estado: EstadoTurno.HABILITADO,
  capacidadMaxima: 8,
  nombreMedico: 'Dra. Elena Vignolo',
  nombreEspecialidad: 'Cardiología',
  nombreConsultorio: 'Consultorio 5',
);

const contextoTurnos = [turnoTerapia, turnoCardio];

const catalogoPrueba = CatalogoReserva(
  especialidades: [
    ReferenciaEspecialidad(id: 1, nombre: 'Terapia', requierePase: false),
    ReferenciaEspecialidad(id: 3, nombre: 'Cardiología', requierePase: true),
  ],
  consultorios: [],
);

/// `Reserva` de prueba (shape D-5: ids + fecha + estado).
Reserva pasada(
  int id,
  DateTime fecha,
  EstadoReserva estado, {
  int turnoId = 1,
}) => Reserva(
  id: id,
  turnoId: turnoId,
  fecha: fecha,
  numeroEnTurno: 1,
  estado: estado,
  especialidadId: turnoId == 99 ? 3 : 1,
);

/// Historial de seed variado: la semilla F4 (helper M1) solo deja las
/// pasadas — las fechas pasadas arriba ya son vencidas para siempre.
final historialSeed = [
  pasada(11, fechaFutura, EstadoReserva.RESERVADO), // «próxima»: sale
  pasada(10, pasadaCercana, EstadoReserva.RESERVADO), // vencida Confirmada
  pasada(9, fechaFutura, EstadoReserva.CANCELADO), // Cancelada
  pasada(8, pasadaLejana, EstadoReserva.EMITIDO), // Emitida
];

List<int> ids(List<VistaReserva> lista) =>
    lista.map((vista) => vista.reserva.id).toList();

/// Líneas de lugar de las Tarjetas, EN ORDEN de aparición en el árbol
/// (mismo criterio de la suite de la hoja: el orden fijado por el
/// contrato SIN re-sort).
List<String> lineasLugar(WidgetTester tester) => tester
    .widgetList<Text>(
      find.byWidgetPredicate(
        (widget) =>
            widget is Text && (widget.data ?? '').startsWith('Consultorio '),
      ),
    )
    .map((text) => text.data!)
    .toList();

/// Repo falso (§6 M3): cuenta CADA llamada del camino (loader 1× +
/// consultas de filtros), guarda orden y últimos parámetros, puede
/// rechazar POR PASO y dejar el historial PENDIENTE (Completer para el
/// placeholder del loader).
class _RepoFalso implements ReservaRepo {
  _RepoFalso({
    this.historial = const [],
    this.filtrado = const [],
    this.pendienteHistorial,
  });

  /// Historial completo SIN filtros (fuente de la semilla del loader).
  List<Reserva> historial;

  /// Resultado de las consultas CON filtros (mini-resultado del repo).
  List<Reserva> filtrado;

  Completer<List<Reserva>>? pendienteHistorial;

  ApiError? rechazoHistorial;
  ApiError? rechazoCatalogo;

  int llamadasHistorial = 0;
  int llamadasCatalogo = 0;
  int llamadasTurnos = 0;
  String? ultimoPaciente;
  FiltroHistorialReservas? ultimosFiltros;

  /// Si es true, las consultas CON filtros LANCEN ErrorServidor (gap 3a:
  /// el fallo es del VM de pasadas, no del loader — va por este flag para
  /// no pisar el rechazo de SEMILLA del loader).
  bool rechazarFiltros = false;

  /// RF-09 (contrato actualizado): estos fakes NO ejercitan la
  /// cancelación; una llamada real rompe el test a propósito.
  @override
  Future<void> cancelarReserva(
    String pacienteId, {
    required int reservaId,
  }) async {
    throw UnimplementedError('RF-09 no se ejercita en estos tests');
  }

  @override
  Future<List<Reserva>> historialReservasPaciente(
    String pacienteId, {
    FiltroHistorialReservas? filtros,
  }) {
    llamadasHistorial++;
    ultimoPaciente = pacienteId;
    ultimosFiltros = filtros;
    final rechazo = rechazoHistorial;
    if (rechazo != null) throw rechazo;
    if (rechazarFiltros && filtros != null) {
      throw const ErrorServidor();
    }
    final futuro = pendienteHistorial;
    if (futuro != null) return futuro.future;
    // Con filtros el repo responde su mini-resultado; sin filtros el
    // historial COMPLETO (único camino de la semilla §5.1).
    return Future.value(filtros == null ? historial : filtrado);
  }

  @override
  Future<CatalogoReserva> cargarCatalogo() {
    llamadasCatalogo++;
    final rechazo = rechazoCatalogo;
    if (rechazo != null) throw rechazo;
    return Future.value(catalogoPrueba);
  }

  @override
  Future<List<TurnoReservable>> listarTurnosHabilitados() {
    llamadasTurnos++;
    return Future.value(contextoTurnos);
  }

  @override
  Future<Map<int, List<DiaDisponible>>> agendasDeTurnos(
    List<TurnoReservable> turnos, {
    DateTime? desde,
    DateTime? hasta,
  }) async => {
    for (final turno in turnos) turno.id: await horariosDeTurno(turno),
  };

  @override
  Future<List<DiaDisponible>> horariosDeTurno(TurnoReservable turno) =>
      throw UnimplementedError('la sección no toca la agenda');

  @override
  Future<Reserva> confirmarReserva({
    required int turnoId,
    required DateTime fecha,
    required String hora,
  }) => throw UnimplementedError('la sección no confirma reservas');

  @override
  Future<DatosPacienteReserva?> datosDelPaciente() =>
      throw UnimplementedError('la sección no pide datos del paciente');

  @override
  Future<List<Reserva>> obtenerReservasPaciente(String pacienteId) =>
      throw UnimplementedError('la sección usa historialReservasPaciente');
}

/// Repo falso de CONSULTAS para los mounts de pantalla completa (una
/// consulta, sin alerta pendiente: corta el ruido del dominio de arriba).
class _ConsultasFalso implements ConsultasRepo {
  @override
  Future<List<ConsultaClinica>> obtenerConsultasPaciente(
    String pacienteId, {
    int? especialidadId,
    DateTime? desde,
    DateTime? hasta,
    OrdenConsultasHistoria orden = OrdenConsultasHistoria.descendente,
  }) => Future.value([
    ConsultaClinica(
      id: 'cons-01',
      pacienteId: 'pac-01',
      medico: 'Dr. Orlando Fernández',
      especialidad: 'Terapia',
      fecha: DateTime(2026, 10, 25, 10, 30),
      motivo: 'Motivo.',
      diagnostico: 'Diagnóstico.',
      tratamiento: 'Tratamiento.',
      instrucciones: 'Instrucciones.',
    ),
  ]);

  @override
  Future<List<Especialidad>> listarEspecialidades() async => const [];

  @override
  Future<String?> marcarNotificacionLeida(String pacienteId) async => null;

  @override
  Future<ConsultaClinica> detalleConsulta(String consultaId) =>
      throw UnimplementedError('todos estos tests no hacen lookup de detalle');
}

/// Monto la SECCIÓN sola (hija directa de un scroll como en la pantalla).
Future<void> _montar(WidgetTester tester, _RepoFalso repo) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.claro,
    home: Scaffold(
      body: SingleChildScrollView(
        child: HistorialReservasSeccion(
          repositorioReservas: repo,
          pacienteId: 'pac-01',
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets(
    'mount con loader OK: encabezado + badge contador + badge del ESTADO real '
    'por fila (correcciones de dominio §2.2)',
    (tester) async {
      final repo = _RepoFalso(historial: historialSeed);
      await _montar(tester, repo);
      await tester.pumpAndSettle();

      // Loader hizo su hidratación EXACTA y la semilla alimenta la lista:
      expect(repo.llamadasHistorial, 1);
      expect(repo.llamadasCatalogo, 1);
      expect(repo.llamadasTurnos, 1);
      expect(repo.ultimoPaciente, 'pac-01'); // RN-08

      // Encabezado de dominio RESERVA (NO «consultas», F8).
      expect(find.text('Historial de reservas'), findsOneWidget);
      expect(find.byType(TarjetaConsulta), findsNWidgets(3));

      // Badge contador con la cantidad de la semilla (3 pasadas = 10, 9, 8).
      expect(find.text('3 reservas'), findsOneWidget);

      // Badges del ESTADO REAL por fila (corrección ①): Confirmada /
      // Cancelada / Emitida — EL LITERAL de `EstadoReserva.etiqueta`,
      // en mayúsculas por el estilo del badge (TarjetaConsulta).
      expect(find.text('CONFIRMADA'), findsOneWidget);
      expect(find.text('CANCELADA'), findsOneWidget);
      expect(find.text('EMITIDA'), findsOneWidget);
      // NUNCA el literal constante «Consulta realizada» (defecto §8.4).
      expect(find.text('CONSULTA REALIZADA'), findsNothing);

      // Nombres por contexto del loader (nada hardcodeado): TODAS las
      // filas del historial van por el turno 1.
      expect(
        find.text('Terapia'),
        findsNWidgets(3), // filas del turno 1 (10, 9 y 8)
      );
      expect(find.byIcon(Icons.error_outline), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'vacío SIN filtros: texto de dominio reserva (corrección ②) y badge en 0',
    (tester) async {
      await _montar(tester, _RepoFalso(historial: const []));
      await tester.pumpAndSettle();

      expect(find.text('0 reservas'), findsOneWidget);
      expect(
        find.text(HistorialReservasSeccion.textoVacioSinFiltros),
        findsOneWidget,
      );
      expect(find.text('No hay reservas con esos filtros.'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Elegir especialidad: el fake recibe UNA consulta con esos parámetros y '
    'la lista se actualiza',
    (tester) async {
      final repo = _RepoFalso(
        historial: historialSeed,
        filtrado: [
          pasada(300, pasadaLejana, EstadoReserva.EMITIDO, turnoId: 99),
        ],
      );
      await _montar(tester, repo);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(FiltrosPasadas.claveEspecialidad));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cardiología').last);
      await tester.pumpAndSettle();

      // Loader 1 (semilla) + filtros 1 = 2 lecturas; la del filtro viaja
      // con los parámetros pedidos (resto null).
      expect(repo.llamadasHistorial, 2);
      final filtros = repo.ultimosFiltros!;
      expect(filtros.especialidadId, 3);
      expect(filtros.desde, isNull);
      expect(filtros.hasta, isNull);
      expect(filtros.orden, isNull);
      // La lista se ACTUALIZA con el resultado del repo (turno 99 → nombres
      // del contexto del loader) y la semilla desaparece.
      expect(
        find.text('Consultorio 5 · Orden MS-300 · Número 1'),
        findsOneWidget,
      );
      expect(find.text('CONFIRMADA'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Limpiar desde la BARRA: vuelve a la semilla SIN consulta extra',
    (tester) async {
      final repo = _RepoFalso(
        historial: historialSeed,
        filtrado: [
          pasada(300, pasadaLejana, EstadoReserva.EMITIDO, turnoId: 99),
        ],
      );
      await _montar(tester, repo);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(FiltrosPasadas.claveEspecialidad));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cardiología').last);
      await tester.pumpAndSettle();
      expect(repo.llamadasHistorial, 2);

      await tester.tap(find.byKey(FiltrosPasadas.claveLimpiar));
      await tester.pumpAndSettle();

      expect(repo.llamadasHistorial, 2); // limpiar NO consulta
      // Semilla de vuelta: la fila EMITIDA de la semilla vuelve.
      expect(find.text('EMITIDA'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Limpiar desde el vacío filtrado: texto correcto y vuelve a semilla sin consulta',
    (tester) async {
      final repo = _RepoFalso(historial: historialSeed, filtrado: const []);
      await _montar(tester, repo);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(FiltrosPasadas.claveEspecialidad));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cardiología').last);
      await tester.pumpAndSettle();
      expect(repo.llamadasHistorial, 2);

      // Vacío DIFERENCIADO con filtros activos (corrección ②).
      expect(
        find.text(HistorialReservasSeccion.textoVacioConFiltros),
        findsOneWidget,
      );
      await tester.tap(find.byKey(HistorialReservasSeccion.claveLimpiarVacio));
      await tester.pumpAndSettle();

      expect(repo.llamadasHistorial, 2); // SIN consulta extra
      expect(
        find.text(HistorialReservasSeccion.textoVacioSinFiltros),
        findsNothing, // hay semilla: NO es el vacío sin filtros
      );
      expect(find.text('EMITIDA'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'loader CARGANDO: placeholder visible (cero componente del dominio) y '
    'NINGUNA lectura de más',
    (tester) async {
      final enVuelo = Completer<List<Reserva>>();
      final repo = _RepoFalso(
        historial: historialSeed,
        pendienteHistorial: enVuelo,
      );
      await _montar(tester, repo);
      await tester.pump(); // una pasada de fotograma (sin settle del futuro)

      expect(
        find.byKey(HistorialReservasSeccion.claveCargando),
        findsOneWidget,
      );
      expect(find.byType(TarjetaConsulta), findsNothing);
      expect(repo.llamadasHistorial, 1); // solo la lectura de la semilla
      expect(repo.llamadasCatalogo, 0, reason: 'la secuencia aún no avanzó');

      enVuelo.complete(historialSeed);
      await tester.pumpAndSettle();
      expect(find.text('Historial de reservas'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'loader ERROR: banner + Reintentar re-hidrata (con éxito; consultas no '
    'montadas acá — el test completo está abajo)',
    (tester) async {
      const mensaje = 'Tu sesión expiró. Ingresá de nuevo.';
      final repo = _RepoFalso(historial: historialSeed)
        ..rechazoHistorial = ErrorSesion(mensaje, 401);
      await _montar(tester, repo);
      await tester.pumpAndSettle();

      // Banner del LOADER con mensajeDeBackend tal cual (RNF-09).
      expect(find.byKey(HistorialReservasSeccion.claveBanner), findsOneWidget);
      expect(find.text(mensaje), findsOneWidget);
      expect(find.text('Historial de reservas'), findsNothing);

      // Reintentar (fallo desconectado): rehidrata y muestra la sección.
      repo.rechazoHistorial = null;
      await tester.tap(find.byKey(HistorialReservasSeccion.claveReintentar));
      await tester.pumpAndSettle();

      expect(find.text(mensaje), findsNothing);
      expect(find.text('Historial de reservas'), findsOneWidget);
      expect(find.text('3 reservas'), findsOneWidget);
      expect(repo.llamadasHistorial, 2); // 1 falló + 1 reintento OK
      expect(repo.llamadasCatalogo, 1); // la hidratación completa del re
      expect(repo.llamadasTurnos, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('PANTALLA COMPLETA: consultas de arriba INTACTAS + sección RF-10 coexistente '
      'abajo (dominios NO fusionados, F8)', (tester) async {
    final reservasFalso = _RepoFalso(historial: historialSeed);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              child: HistoriaClinicaMovilView(
                repositorio: _ConsultasFalso(),
                repositorioReservas: reservasFalso,
                pacienteId: 'pac-01',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Arriba: el dominio consultas intacto (encabezado + contador + fila).
    expect(find.text('Consultas realizadas'), findsOneWidget);
    expect(find.text('1 consulta'), findsOneWidget);
    expect(find.text('Realizada'), findsOneWidget); // badge de la consulta
    expect(find.text('De la más reciente a la más antigua'), findsOneWidget);
    // Abajo: la sección de reservas con SU dominio (título, hint, badges).
    expect(find.text('Historial de reservas'), findsOneWidget);
    expect(find.text('3 reservas'), findsOneWidget);
    expect(find.text('CANCELADA'), findsOneWidget);
    expect(find.byType(TarjetaConsulta), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Sin overflow a 320px con la sección llena (estilo de la suite de la hoja)',
    (tester) async {
      final repo = _RepoFalso(historial: historialSeed);
      await tester.binding.setSurfaceSize(const Size(320, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await _montar(tester, repo);
      await tester.pumpAndSettle();

      expect(find.text('Historial de reservas'), findsOneWidget);
      expect(find.byType(TarjetaConsulta), findsNWidgets(3));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Pantalla completa sin overflow a 320px (consultas + sección juntas)',
    (tester) async {
      final reservasFalso = _RepoFalso(historial: historialSeed);
      await tester.binding.setSurfaceSize(const Size(320, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            body: SafeArea(
              child: SingleChildScrollView(
                child: HistoriaClinicaMovilView(
                  repositorio: _ConsultasFalso(),
                  repositorioReservas: reservasFalso,
                  pacienteId: 'pac-01',
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Consultas realizadas'), findsOneWidget);
      expect(find.text('Historial de reservas'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Doble-tap rápido de Reintentar en el banner del LOADER: solo UNA '
      'hidratación (guard del VM + disabled UX)', (tester) async {
    const mensaje = 'Tu sesión expiró. Ingresá de nuevo.';
    final repo = _RepoFalso(historial: historialSeed)
      ..rechazoHistorial = const ErrorSesion(mensaje, 401);
    await _montar(tester, repo);
    await tester.pumpAndSettle();

    // El banner del loader está visible con SU botón.
    expect(find.byKey(HistorialReservasSeccion.claveBanner), findsOneWidget);
    expect(
      find.byKey(HistorialReservasSeccion.claveReintentar),
      findsOneWidget,
    );

    // El reintento pasará a estar EN VUELO: sin rechazo + historial pendiente.
    final enVuelo = Completer<List<Reserva>>();
    repo
      ..rechazoHistorial = null
      ..pendienteHistorial = enVuelo;

    // Doble-tap SIN pump intermedio: el árbol aún muestra el botón, así
    // que AMBOS taps disparan al mismo VM — el guard ignora el segundo.
    await tester.tap(find.byKey(HistorialReservasSeccion.claveReintentar));
    await tester.tap(find.byKey(HistorialReservasSeccion.claveReintentar));

    // Frame: banner limpio al arrancar ⇒ placeholder de la hidratación.
    await tester.pump();
    expect(find.byKey(HistorialReservasSeccion.claveCargando), findsOneWidget);
    await tester.pump();

    // Contador ANTES de resolver: carga fallada + UN reintento (el
    // doble-tap NO suma).
    expect(repo.llamadasHistorial, 2);

    // La única en vuelo resuelve → la sección queda lista (converge).
    enVuelo.complete(historialSeed);
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Historial de reservas'), findsOneWidget);
    expect(find.text('3 reservas'), findsOneWidget);
    expect(find.text(mensaje), findsNothing);
    expect(repo.llamadasHistorial, 2, reason: 'UNA sola hidratación extra');
    expect(repo.llamadasCatalogo, 1);
    expect(repo.llamadasTurnos, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Chequeo 3a · consulta FILTRADA del VM de pasadas FALLA: banner del VM '
    'ENCIMA, lista previa intacta y su Reintentar reconsulta con los '
    'filtros vigentes',
    (tester) async {
      final repo = _RepoFalso(historial: historialSeed);
      await _montar(tester, repo);
      await tester.pumpAndSettle(); // listo: semilla con 3 filas

      // El fallo va en la consulta FILTRADA del VM (no en el loader).
      repo.rechazarFiltros = true;
      await tester.tap(find.byKey(FiltrosPasadas.claveOrdenAntiguas));
      await tester.pumpAndSettle();
      expect(repo.llamadasHistorial, 2); // semilla + consulta fallada

      // Banner F5 del VM con mensajeDeBackend tal cual (RNF-09)…
      expect(find.text('Ocurrió un problema del servidor.'), findsOneWidget);
      // …ENCIMA del contenido que NO se descarta: la semilla sigue.
      expect(find.text('CONFIRMADA'), findsOneWidget);
      expect(find.text('CANCELADA'), findsOneWidget);
      expect(find.text('EMITIDA'), findsOneWidget);

      // Reintentar del VM (el loader está listo, el texto es ÚNICO en
      // this árbol): repite la query con los filtros VIGENTES.
      repo
        ..rechazarFiltros = false
        // Resultado ASC (antiguo primero) tal como lo ENTREGA el repo.
        ..filtrado = [
          pasada(8, pasadaLejana, EstadoReserva.EMITIDO),
          pasada(6, DateTime(2020, 9, 18, 9), EstadoReserva.CANCELADO),
          pasada(10, pasadaCercana, EstadoReserva.RESERVADO),
        ];
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();

      // Banner fuera, lista nueva con los filtros vigentes re-consultados
      // (el orden lo ENTREGA el contrato — el VM NO re-sortea).
      expect(find.text('Ocurrió un problema del servidor.'), findsNothing);
      expect(repo.llamadasHistorial, 3);
      expect(
        repo.ultimosFiltros!.orden,
        OrdenHistorial.ascendente,
        reason: 'reintento con la MISMA query que falló',
      );
      expect(find.text('3 reservas'), findsOneWidget);
      // El orden EN EL ÁRBOL es el ENTREGADO ASC (ver helper de orden).
      expect(lineasLugar(tester), [
        'Consultorio 3 · Orden MS-8 · Número 1',
        'Consultorio 3 · Orden MS-6 · Número 1',
        'Consultorio 3 · Orden MS-10 · Número 1',
      ]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Chequeo 3b · desmontar la sección con el loader EN VUELO y resolver '
    'DESPUÉS: pump post-dispose no explota, ningún estado fantasma',
    (tester) async {
      final enVuelo = Completer<List<Reserva>>();
      final repo = _RepoFalso(
        historial: historialSeed,
        pendienteHistorial: enVuelo,
      );
      await _montar(tester, repo);
      await tester.pump();
      expect(
        find.byKey(HistorialReservasSeccion.claveCargando),
        findsOneWidget,
      );

      // Desmontar con la hidratación en vuelo (el VM completo pasa a disposed).
      await tester.pumpWidget(MaterialApp(home: Scaffold()));
      await tester.pumpAndSettle();
      expect(find.byKey(HistorialReservasSeccion.claveCargando), findsNothing);

      // El futuro RESUELVE con la vista ya desmontada: la guard de la casa
      // (disposed listener + mounted) lo absorbe — el pump post-dispose
      // no debe explotar ni levantar estados fantasma.
      enVuelo.complete(historialSeed);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
