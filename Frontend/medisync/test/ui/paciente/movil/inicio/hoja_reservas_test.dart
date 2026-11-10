// Widget tests de la hoja «Mis reservas» con la solapa «Pasadas» FILTRADA
// (RF-10, plan Móvil 5 §6 M3): apertura gratuita (semilla SIN spinner NI
// llamadas al repo), consulta con los parámetros de especialidad/orden/
// fechas, limpiar (desde la barra Y desde el estado vacío filtrado) sin
// consulta, estado vacío DIFERENCIADO, banner de error F5/F6 con
// `mensajeDeBackend` + reintentar y cero overflow a 320px.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:medisync/data/repositories/reserva_repo.dart';
import 'package:medisync/data/repositories/reserva_repo_mock.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/catalogo_reserva.dart';
import 'package:medisync/domain/models/disponibilidad.dart';
import 'package:medisync/domain/models/filtro_historial.dart';
import 'package:medisync/domain/models/reserva.dart';
import 'package:medisync/domain/models/turno.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/movil/inicio/filtros_pasadas.dart';
import 'package:medisync/ui/paciente/movil/inicio/hoja_reservas.dart';
import 'package:medisync/ui/paciente/movil/presentacion_reserva.dart';

/// Reserva de prueba con fecha/hora exactas del plan móvil 0, presentada
/// con el helper M1.2 (`VistaReserva`): los NOMBRES no son de dominio — se
/// resuelven por el contexto del turno (`TurnoReservable`).
final contextoTerapia = [
  const TurnoReservable(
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
  ),
  const TurnoReservable(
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
  ),
];

/// Catálogo de contexto (dropdown de la barra + nombres, regla 1 AGENTS.md).
const catalogoPrueba = CatalogoReserva(
  especialidades: [
    ReferenciaEspecialidad(id: 1, nombre: 'Terapia', requierePase: false),
    ReferenciaEspecialidad(id: 3, nombre: 'Cardiología', requierePase: true),
    ReferenciaEspecialidad(id: 9, nombre: 'Oftalmología', requierePase: true),
  ],
  consultorios: [],
);

/// Repo falso con CONTADOR (§6 M2/M3): anota cada llamada a
/// `historialReservasPaciente` (paciente + filtros del record) y devuelve
/// la lista armada o lanza el `ApiError` fijado (RNF-09). Las demás firmas
/// D-5 jamás las toca el VM de la hoja.
class _RepoFalso implements ReservaRepo {
  /// RF-09: los fakes de esta albergan lecturas/creación; cancelar es TODO
  /// de la integración — stub no-op solo para conformar la interface.
  @override
  Future<void> cancelarReserva(
    String pacienteId, {
    required int reservaId,
  }) => Future.value();

  _RepoFalso({this.resultado = const <Reserva>[]});

  List<Reserva> resultado;

  /// Si no es null, la PRÓXIMA consulta lanza tal cual (RNF-09).
  ApiError? rechazo;

  int llamadas = 0;
  String? ultimoPacienteId;
  FiltroHistorialReservas? ultimosFiltros;

  @override
  Future<List<Reserva>> historialReservasPaciente(
    String pacienteId, {
    FiltroHistorialReservas? filtros,
  }) {
    llamadas++;
    ultimoPacienteId = pacienteId;
    ultimosFiltros = filtros;
    final rechazoFijado = rechazo;
    if (rechazoFijado != null) throw rechazoFijado;
    return Future.value(resultado);
  }

  @override
  Future<CatalogoReserva> cargarCatalogo() =>
      throw UnimplementedError('la hoja nunca carga catálogo (contexto por params)');

  @override
  Future<List<TurnoReservable>> listarTurnosHabilitados() =>
      throw UnimplementedError('la hoja nunca lista turnos (contexto por params)');

  @override
  Future<List<DiaDisponible>> horariosDeTurno(TurnoReservable turno) =>
      throw UnimplementedError('la hoja no toca la agenda');

  @override
  Future<Reserva> confirmarReserva({
    required int turnoId,
    required DateTime fecha,
    required String hora,
  }) =>
      throw UnimplementedError('la hoja no confirma reservas');

  @override
  Future<DatosPacienteReserva?> datosDelPaciente() =>
      throw UnimplementedError('la hoja no pide datos del paciente');

  @override
  Future<List<Reserva>> obtenerReservasPaciente(String pacienteId) =>
      throw UnimplementedError('la hoja solo consulta con filtros');
}

/// `Reserva` EMITIDA de prueba (siempre «pasada» en la segmentación F4,
/// independiente del reloj): turno 1 → Terapia/Consultorio 3; turno 99 →
/// Cardiología/Consultorio 5 (filas del resultado filtrado).
Reserva pasada(int id, DateTime fecha, {int turnoId = 1}) => Reserva(
      id: id,
      turnoId: turnoId,
      fecha: fecha,
      numeroEnTurno: 1,
      estado: EstadoReserva.EMITIDO,
      medicoId: turnoId == 99 ? 9 : 1,
      especialidadId: turnoId == 99 ? 3 : 1,
      pacienteId: 1,
    );

/// Vista de una reserva de la SEMILLA (fechas 2026 pasadas de la demo).
VistaReserva vistaSemilla(
  int id,
  int mes,
  int dia,
  int hora, {
  int? numero,
  EstadoReserva estado = EstadoReserva.RESERVADO,
}) =>
    VistaReserva(
      Reserva(
        id: id,
        turnoId: 1,
        fecha: DateTime(2026, mes, dia, hora, 30),
        numeroEnTurno: numero ?? 1,
        estado: estado,
        medicoId: 1,
        especialidadId: 1,
        pacienteId: 1,
      ),
      turnos: contextoTerapia,
    );

/// Mes en español (el mismo formato largo de `formatearDiaMes`), para
/// verificar el texto de la selección del rango de fechas.
const _meses = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];
String mesEnEspanol(int mes) => _meses[mes - 1];

/// Líneas de lugar de las tarjetas, EN ORDEN de aparición (los tests
/// fijan el orden entregado por el contrato, SIN re-sort).
List<String> ordenEnArbol(WidgetTester tester) => tester
    .widgetList<Text>(
      find.byWidgetPredicate(
        (widget) =>
            widget is Text && (widget.data ?? '').startsWith('Consultorio '),
      ),
    )
    .map((text) => text.data!)
    .toList();

Future<void> montar(
  WidgetTester tester, {
  List<VistaReserva> reservas = const [],
  List<VistaReserva> reservasPasadas = const [],
  ReservaRepo? repositorio,
  CatalogoReserva? catalogo,
}) =>
    tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: HojaReservas(
            reservas: reservas,
            reservasPasadas: reservasPasadas,
            repositorio: repositorio ?? _RepoFalso(),
            pacienteId: 'pac-01',
            contextoTurnos: contextoTerapia,
            contextoCatalogo: catalogo ?? catalogoPrueba,
          ),
        ),
      ),
    );

/// Router mínimo: pantalla base que abre la hoja (como llama el portal)
/// y la vista destino del pie "Reservar orden".
GoRouter routerPrueba() => GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      name: 'hoja',
      builder: (context, _) => Scaffold(
        body: Center(
          child: FilledButton(
            onPressed: () => mostrarHojaReservas(
              context,
              reservas: [vistaSemilla(74921, 11, 6, 10, numero: 7)],
              reservasPasadas: const [],
              repositorio: ReservaRepoMock(),
              pacienteId: 'pac-01',
            ),
            child: const Text('Abrir hoja'),
          ),
        ),
      ),
    ),
    GoRoute(
      path: RutaApp.pacienteReservarOrden.path,
      name: RutaApp.pacienteReservarOrden.name,
      builder: (_, _) => const Text('Vista Reservar orden'),
    ),
  ],
);

void main() {
  testWidgets(
    'Abrir la hoja es GRATUITO: Pasadas muestra la semilla sin spinner ni llamadas al repo',
    (tester) async {
      // RF-09 (plan móvil 9 M3): cada fila lleva el pie de cancelación
      // (más alto); se sube la superficie para VER las dos filas juntas —
      // sin tocar el contenido del assertion.
      await tester.binding.setSurfaceSize(const Size(800, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repo = _RepoFalso();
      await montar(
        tester,
        reservasPasadas: [
          vistaSemilla(74170, 10, 25, 10, numero: 6),
          vistaSemilla(73152, 10, 2, 9),
        ],
        repositorio: repo,
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Pasadas'));
      await tester.pumpAndSettle();

      // Cero llamadas al abrir la hoja ni al entrar a la solapa (§7.2).
      expect(repo.llamadas, 0);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      // Desc: la más reciente (10/25) primero (la semilla llega desc y el
      // VM la presenta SIN re-sort: el orden lo entrega el contrato).
      expect(
        ordenEnArbol(tester),
        [
          'Consultorio 3 · Orden MS-74170 · Número 6',
          'Consultorio 3 · Orden MS-73152 · Número 1',
        ],
      );
      // En Pasadas el badge cambia a "realizada" (token de la casa).
      expect(find.text('CONSULTA REALIZADA'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Elegir especialidad: el fake recibe la consulta con ese parámetro y la lista se actualiza',
    (tester) async {
      final repo = _RepoFalso(
        resultado: [pasada(300, DateTime(2021, 5, 10, 9), turnoId: 99)],
      );
      await montar(
        tester,
        reservasPasadas: [vistaSemilla(74170, 10, 25, 10, numero: 6)],
        repositorio: repo,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pasadas'));
      await tester.pumpAndSettle();

      // Dropdown de especialidad: «Todas» vigente → Cardiología (id 3).
      await tester.tap(find.byKey(FiltrosPasadas.claveEspecialidad));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cardiología').last);
      await tester.pumpAndSettle();

      // El fake recibió la consulta con ESOS parámetros (y el resto null).
      expect(repo.llamadas, 1);
      expect(repo.ultimoPacienteId, 'pac-01');
      final filtros = repo.ultimosFiltros!;
      expect(filtros.especialidadId, 3);
      expect(filtros.desde, isNull);
      expect(filtros.hasta, isNull);
      expect(filtros.orden, isNull);
      // La lista se actualiza con el resultado del repo (nombres por
      // contexto del turno 99) — la semilla desaparece.
      expect(
        find.text('Consultorio 5 · Orden MS-300 · Número 1'),
        findsOneWidget,
      );
      expect(
        find.text('Consultorio 3 · Orden MS-74170 · Número 6'),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Elegir orden: el fake recibe el orden pedido y la lista respeta el ENTREGADO (sin re-sort)',
    (tester) async {
      // Superficie alta: las 3 tarjetas del resultado deben estar
      // visibles en el viewport (la lista es scrollable — como en real).
      await tester.binding.setSurfaceSize(const Size(430, 1100));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      // Resultado ASC (antiguas primero) tal como lo ENTREGA el repo.
      final repo = _RepoFalso(
        resultado: [
          pasada(8, DateTime(2020, 5, 10, 9)),
          pasada(6, DateTime(2020, 9, 18, 9)),
          pasada(10, DateTime(2021, 3, 2, 9)),
        ],
      );
      await montar(
        tester,
        reservasPasadas: [vistaSemilla(74170, 10, 25, 10, numero: 6)],
        repositorio: repo,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pasadas'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(FiltrosPasadas.claveOrdenAntiguas));
      await tester.pumpAndSettle();

      expect(repo.llamadas, 1);
      expect(repo.ultimosFiltros!.orden, OrdenHistorial.ascendente);
      // «Más antiguas primero»: el orden ENTRA del repo y NO se re-ordena.
      expect(ordenEnArbol(tester), [
        'Consultorio 3 · Orden MS-8 · Número 1',
        'Consultorio 3 · Orden MS-6 · Número 1',
        'Consultorio 3 · Orden MS-10 · Número 1',
      ]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Elegir rango de fechas: showDateRangePicker con helpText propio y el fake recibe desde/hasta',
    (tester) async {
      final repo = _RepoFalso(
        resultado: [pasada(310, DateTime(2024, 11, 10, 9))],
      );
      await montar(
        tester,
        reservasPasadas: [vistaSemilla(74170, 10, 25, 10, numero: 6)],
        repositorio: repo,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pasadas'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(FiltrosPasadas.claveRangoFechas));
      await tester.pumpAndSettle();
      // helpText del plan (§6 M3).
      expect(find.text('Rango de la consulta'), findsOneWidget);
      // El grid del picker cachea el mes vecino (dos Text('10') posibles):
      // tomo los días del PRIMER mes-item del árbol — los dos toques caen
      // en el MISMO mes de todos modos (se aserta la correspondencia
      // 10/20, no el calendario real).
      await tester.tap(
        find.descendant(
          of: find.byType(DateRangePickerDialog),
          matching: find.text('10').first,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(DateRangePickerDialog),
          matching: find.text('20').first,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(repo.llamadas, 1);
      final filtros = repo.ultimosFiltros!;
      // Mapeo 1:1 del picker inclusivo al record (§5.1): día 10 → día 20,
      // el mismo mes (parte-date, sin horas de por medio).
      expect(filtros.desde!.day, 10);
      expect(filtros.hasta!.day, 20);
      expect(filtros.desde!.month, filtros.hasta!.month);
      expect(filtros.desde!.year, filtros.hasta!.year);
      expect(filtros.orden, isNull);
      // El texto del botón refleja la selección con `formatearDiaMes`.
      final mes = mesEnEspanol(filtros.desde!.month);
      expect(
        find.text('10 de $mes – 20 de $mes'),
        findsOneWidget,
      );
      // La lista se actualiza con el resultado del repo.
      expect(
        find.text('Consultorio 3 · Orden MS-310 · Número 1'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Limpiar desde la BARRA: vuelve a la semilla SIN consulta extra',
    (tester) async {
      // RF-09 (plan móvil 9 M3): los pies de cancelación agrandan las
      // filas — superficie más alta para ver ambas filas juntas.
      await tester.binding.setSurfaceSize(const Size(800, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repo = _RepoFalso(
        resultado: [pasada(300, DateTime(2021, 5, 10, 9), turnoId: 99)],
      );
      await montar(
        tester,
        reservasPasadas: [
          vistaSemilla(74170, 10, 25, 10, numero: 6),
          vistaSemilla(73152, 10, 2, 9),
        ],
        repositorio: repo,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pasadas'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(FiltrosPasadas.claveEspecialidad));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cardiología').last);
      await tester.pumpAndSettle();
      expect(repo.llamadas, 1);
      expect(
        find.text('Consultorio 5 · Orden MS-300 · Número 1'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(FiltrosPasadas.claveLimpiar));
      await tester.pumpAndSettle();

      expect(repo.llamadas, 1); // NINGUNA consulta extra (§7.1)
      expect(repo.ultimosFiltros!.especialidadId, 3); // la última fue esa
      expect(ordenEnArbol(tester), [
        'Consultorio 3 · Orden MS-74170 · Número 6',
        'Consultorio 3 · Orden MS-73152 · Número 1',
      ]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Limpiar desde el ESTADO VACÍO filtrado: texto correcto y vuelve a la semilla sin consulta',
    (tester) async {
      final repo = _RepoFalso(); // resultado vacío ⇒ estado vacío filtrado
      await montar(
        tester,
        reservasPasadas: [vistaSemilla(74170, 10, 25, 10, numero: 6)],
        repositorio: repo,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pasadas'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(FiltrosPasadas.claveEspecialidad));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cardiología').last);
      await tester.pumpAndSettle();
      expect(repo.llamadas, 1);
      // Estado vacío DIFERENCIADO (con filtros activos).
      expect(find.text('No hay reservas con esos filtros.'), findsOneWidget);
      expect(
        find.text('No tenés consultas pasadas todavía.'),
        findsNothing,
      );

      await tester.tap(
        find.byKey(const Key('filtros-pasadas-limpiar-vacio')),
      );
      await tester.pumpAndSettle();

      expect(repo.llamadas, 1); // limpiar NO consulta
      // Sin filtros: texto del historial y semilla de vuelta.
      expect(
        find.text('No tenés consultas pasadas todavía.'),
        findsNothing, // hay semilla: NO es estado vacío
      );
      expect(
        find.text('Consultorio 3 · Orden MS-74170 · Número 6'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Estado vacío de Pasadas SIN filtros: texto del historial del mockup',
    (tester) async {
      await montar(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pasadas'));
      await tester.pumpAndSettle();
      expect(
        find.text('No tenés consultas pasadas todavía.'),
        findsOneWidget,
      );
      expect(find.text('No hay reservas con esos filtros.'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Error 401: banner con mensajeDeBackend + lista previa intacta; reintentar reconsulta',
    (tester) async {
      final repo = _RepoFalso(
        resultado: [pasada(300, DateTime(2021, 5, 10, 9), turnoId: 99)],
      );
      await montar(
        tester,
        reservasPasadas: [vistaSemilla(74170, 10, 25, 10, numero: 6)],
        repositorio: repo,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pasadas'));
      await tester.pumpAndSettle();

      // Consulta exitosa: lista vigente.
      await tester.tap(find.byKey(FiltrosPasadas.claveEspecialidad));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cardiología').last);
      await tester.pumpAndSettle();
      expect(
        find.text('Consultorio 5 · Orden MS-300 · Número 1'),
        findsOneWidget,
      );

      // Segunda consulta (orden) que FALLA: banner arriba, lista previa
      // INTACTA (F5 — no se descarta la lista al fallar).
      repo
        ..rechazo = const ErrorSesion('Tu sesión expiró. Ingresá de nuevo.', 401)
        ..resultado = [pasada(999, DateTime(2030, 2, 20, 9))];
      await tester.tap(find.byKey(FiltrosPasadas.claveOrdenAntiguas));
      await tester.pumpAndSettle();
      expect(repo.llamadas, 2);
      expect(
        find.text('Tu sesión expiró. Ingresá de nuevo.'),
        findsOneWidget,
      );
      expect(find.text('Reintentar'), findsOneWidget);
      expect(
        find.text('Consultorio 5 · Orden MS-300 · Número 1'),
        findsOneWidget,
      );
      expect(
        find.text('Consultorio 3 · Orden MS-999 · Número 1'),
        findsNothing,
      );

      // Reintentar: MISMA query vigente, banner fuera, lista nueva.
      repo
        ..rechazo = null
        ..resultado = [pasada(301, DateTime(2021, 6, 11, 9), turnoId: 99)];
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();
      expect(repo.llamadas, 3);
      expect(repo.ultimosFiltros!.especialidadId, 3);
      expect(repo.ultimosFiltros!.orden, OrdenHistorial.ascendente);
      expect(
        find.text('Tu sesión expiró. Ingresá de nuevo.'),
        findsNothing,
      );
      expect(
        find.text('Consultorio 5 · Orden MS-301 · Número 1'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Error 5xx: banner «Ocurrió un problema del servidor.» con la semilla intacta',
    (tester) async {
      final repo = _RepoFalso()
        ..rechazo = const ErrorServidor();
      await montar(
        tester,
        reservasPasadas: [vistaSemilla(74170, 10, 25, 10, numero: 6)],
        repositorio: repo,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pasadas'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(FiltrosPasadas.claveOrdenRecientes));
      await tester.pumpAndSettle();
      expect(repo.llamadas, 1);
      expect(
        find.text('Ocurrió un problema del servidor.'),
        findsOneWidget,
      );
      // La semilla queda INTACTA debajo del banner.
      expect(
        find.text('Consultorio 3 · Orden MS-74170 · Número 6'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Solapa Próximas: lista asc con las futuras y badge del estado (RF-11 intacta)',
    (tester) async {
      await montar(
        tester,
        reservas: [
          vistaSemilla(74922, 11, 13, 9),
          vistaSemilla(74921, 11, 6, 10, numero: 7),
        ],
      );
      await tester.pumpAndSettle();

      expect(find.text('Mis reservas'), findsOneWidget);
      expect(find.text('Próximas'), findsOneWidget);
      expect(find.text('Pasadas'), findsOneWidget);
      expect(
        ordenEnArbol(tester),
        [
          'Consultorio 3 · Orden MS-74921 · Número 7',
          'Consultorio 3 · Orden MS-74922 · Número 1',
        ],
      );
      expect(find.text('CONSULTA AGENDADA'), findsNWidgets(2));
      // En Próximas NO hay barra de filtros (es propia de «Pasadas»).
      expect(find.byKey(FiltrosPasadas.claveBarra), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Sin reservasPasadas inyectadas el default es la lista del VM (vacía)',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            body: HojaReservas(
              reservas: [vistaSemilla(74921, 11, 6, 10, numero: 7)],
              repositorio: _RepoFalso(),
              pacienteId: 'pac-01',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Pasadas'));
      await tester.pumpAndSettle();
      // M1.4 (plan Móvil 4): el historial vie el VM del portal
      // (obtenerReservasPaciente, RF-10) — sin inyección NO hay semillas
      // demo de pasadas: estado vacío con el texto del mockup.
      expect(
        find.text('No tenés consultas pasadas todavía.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'El pie "Reservar orden" sigue navegando (regresión del plan 0)',
    (tester) async {
      final router = routerPrueba();
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Abrir hoja'));
      await tester.pumpAndSettle();
      expect(find.text('Próximas'), findsOneWidget);
      expect(find.text('Pasadas'), findsOneWidget);
      await tester.tap(find.text('Reservar orden'));
      await tester.pumpAndSettle();
      // M3.3 del plan «botón atrás»: el pie navega por la FACHADA
      // (abrirPantallaMovilEn = pushNamed tras el pop del sheet) y el URI
      // del provider NO refleja push imperativo — la lectura va por la
      // configuración del delegate. Destino esperado EXACTO intacto.
      expect(
        router.routerDelegate.currentConfiguration.last.route.name,
        RutaApp.pacienteReservarOrden.name,
      );
      expect(find.text('Mis reservas'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Sin overflow a 320px: barra de filtros apilada con dropdown lleno + limpiar',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final repo = _RepoFalso(
        resultado: [pasada(300, DateTime(2021, 5, 10, 9), turnoId: 99)],
      );
      await montar(
        tester,
        reservas: [vistaSemilla(74921, 11, 6, 10, numero: 7)],
        reservasPasadas: [vistaSemilla(74170, 10, 25, 10, numero: 6)],
        repositorio: repo,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pasadas'));
      await tester.pumpAndSettle();

      // Barra presente, con el botón de rango y el limpiar (deshabilitado).
      expect(find.byKey(FiltrosPasadas.claveBarra), findsOneWidget);
      expect(
        find.byKey(FiltrosPasadas.claveRangoFechas),
        findsOneWidget,
      );
      // Elegir especialidad + orden: la lista filtrada y limpiar habilitado
      // conviven sin overflow a 320px.
      await tester.tap(find.byKey(FiltrosPasadas.claveEspecialidad));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oftalmología').last);
      await tester.pumpAndSettle();
      expect(repo.llamadas, 1);
      expect(
        find.text('Consultorio 5 · Orden MS-300 · Número 1'),
        findsOneWidget,
      );
      expect(find.byKey(FiltrosPasadas.claveLimpiar), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'Historial del mock unificado (RF-10): pasadas desc y del paciente demo',
    () async {
      // El mismo reloj fijo del resto de la suite del CU 2.2.
      final repo = ReservaRepoMock(ahora: () => DateTime(2026, 10, 26, 8));
      final historial =
          (await repo.obtenerReservasPaciente('pac-01')).toList();

      expect(historial, hasLength(5));
      // Recientes primero (orden default del backend): próximas arriba…
      expect(
        historial.map((reserva) => reserva.id),
        [74922, 74921, 74170, 73152, 72980],
      );
      // …y las PASADAS (hace 7/30/60 días relativas al reloj) en desc:
      // 74170 (hace 7) → 73152 (hace 30) → 72980 (hace 60).
      final pasadas = historial.skip(2).toList();
      expect(pasadas[0].fecha.isBefore(DateTime(2026, 10, 26)), isTrue);
      expect(pasadas[1].fecha.isBefore(pasadas[0].fecha), isTrue);
      expect(pasadas.map((reserva) => reserva.estado).every(
            (estado) => estado == EstadoReserva.RESERVADO,
          ),
          isTrue);
    },
  );
}
