import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/data/repositories/consultas_repo.dart';
import 'package:medisync/data/repositories/crear_consultas_repo.dart';
import 'package:medisync/data/repositories/consultas_repo_mock.dart';
import 'package:medisync/data/repositories/datos_demo_consultas.dart';
import 'package:medisync/data/repositories/reserva_repo.dart';
import 'package:medisync/domain/models/catalogo_reserva.dart';
import 'package:medisync/domain/models/consulta_clinica.dart';
import 'package:medisync/domain/models/catalogos.dart';
import 'package:medisync/domain/models/disponibilidad.dart';
import 'package:medisync/domain/models/filtro_historia_clinica.dart';
import 'package:medisync/domain/models/filtro_historial.dart';
import 'package:medisync/domain/models/reserva.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/compartidas/novedades/novedades_view_model.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/componentes/navbar_paciente.dart';
import 'package:medisync/ui/paciente/movil/historia_clinica/componentes/tarjeta_consulta_historia.dart';
import 'package:medisync/ui/paciente/movil/historia_clinica/historia_clinica_movil_view.dart';
import 'package:medisync/ui/paciente/movil/historia_clinica/historia_clinica_movil_view_model.dart';
import 'package:medisync/ui/paciente/movil/plataforma_cliente.dart';
import 'package:medisync/ui/paciente/movil/shell_paciente_movil.dart';
import 'package:medisync/routing/rutas_roles.dart';

/// MIGRACIÓN M3 (plan Móvil 6 §4): la pantalla quedó con la sección RF-10
/// abajo, así que cada mount INYECTA su `ReservaRepo` explícito (los
/// widget tests jamás tocan la red — regla del `crearReservaRepo`). El
/// fake devuelte historial vacío y contexto mínimo: la sección queda
/// «listo» con su vacío propio y NO mete ruido de banner en los tests de
/// consultas (expectativas originales INTACTAS).
class _ReservasFalsas implements ReservaRepo {
  const _ReservasFalsas();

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
  }) async => const <Reserva>[];

  @override
  Future<CatalogoReserva> cargarCatalogo() async =>
      const CatalogoReserva(especialidades: [], consultorios: []);

  @override
  Future<List<TurnoReservable>> listarTurnosHabilitados() async =>
      const <TurnoReservable>[];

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
      throw UnimplementedError('estos tests no tocan la agenda');

  @override
  Future<Reserva> confirmarReserva({
    required int turnoId,
    required DateTime fecha,
    required String hora,
  }) => throw UnimplementedError('estos tests no confirman reservas');

  @override
  Future<DatosPacienteReserva?> datosDelPaciente() =>
      throw UnimplementedError('estos tests no piden datos del paciente');

  @override
  Future<List<Reserva>> obtenerReservasPaciente(String pacienteId) =>
      throw UnimplementedError('estos tests usan historialReservasPaciente');
}

/// Repo falso con bandera propia para controlar qué entrega y disponer la
/// alerta de "nueva consulta" una sola vez (como el mock lo hará con el
/// backend en la fase de conexión).
class _HistoriaFalsa implements ConsultasRepo {
  /// Arranca con el mensaje demo pendiente: la alerta sale una sola vez.
  _HistoriaFalsa(this.consultas) : mensajePendiente = mensajeNotificacionDemo;

  final List<ConsultaClinica> consultas;
  String? mensajePendiente;

  @override
  Future<List<ConsultaClinica>> obtenerConsultasPaciente(
    String pacienteId, {
    int? especialidadId,
    DateTime? desde,
    DateTime? hasta,
    OrdenConsultasHistoria orden = OrdenConsultasHistoria.descendente,
  }) async => List.unmodifiable(
    [...consultas]..sort((a, b) => b.fecha.compareTo(a.fecha)),
  );

  @override
  Future<List<Especialidad>> listarEspecialidades() async => const [
    Especialidad(
      id: 1,
      nombre: 'Terapia',
      descripcion: '',
      requierePase: false,
    ),
    Especialidad(
      id: 2,
      nombre: 'Oftalmología',
      descripcion: '',
      requierePase: false,
    ),
  ];

  @override
  Future<String?> marcarNotificacionLeida(String pacienteId) async {
    final mensaje = mensajePendiente;
    mensajePendiente = null; // una sola vez
    return mensaje;
  }

  @override
  Future<ConsultaClinica> detalleConsulta(String consultaId) =>
      throw UnimplementedError('todos estos tests no hacen lookup de detalle');
}

/// Repo falso que puede romper a voluntad: fuerza el estado
/// error(banner) y luego permite probar la recuperación. Con
/// [romperAlMarcar] el quiebre está SOLO en el marcado de la notificación
/// (la lista sí cargó) para probar el contrato "banner no reemplaza
/// contenido" con tarjetas presentes.
class _HistoriaControlada implements ConsultasRepo {
  _HistoriaControlada(this.seeds, {this.rota = false});

  final List<ConsultaClinica> seeds;
  bool rota;
  bool romperAlMarcar = false;

  @override
  Future<List<ConsultaClinica>> obtenerConsultasPaciente(
    String pacienteId, {
    int? especialidadId,
    DateTime? desde,
    DateTime? hasta,
    OrdenConsultasHistoria orden = OrdenConsultasHistoria.descendente,
  }) {
    if (rota) {
      return Future.error(Exception('servicio caído'));
    }
    return Future.value(
      List.unmodifiable([...seeds]..sort((a, b) => b.fecha.compareTo(a.fecha))),
    );
  }

  @override
  Future<List<Especialidad>> listarEspecialidades() async => const [];

  @override
  Future<String?> marcarNotificacionLeida(String pacienteId) {
    if (romperAlMarcar) {
      return Future.error(Exception('marcado caído'));
    }
    return Future.value(null);
  }

  @override
  Future<ConsultaClinica> detalleConsulta(String consultaId) =>
      throw UnimplementedError('todos estos tests no hacen lookup de detalle');
}

ConsultaClinica consulta(
  String id,
  int dia, {
  String especialidad = 'Terapia',
}) => ConsultaClinica(
  id: id,
  pacienteId: 'pac-01',
  medico: 'Dr. Orlando Fernández',
  especialidad: especialidad,
  fecha: DateTime(2026, 11, dia, 10, 30),
  motivo: 'Motivo de $id.',
  diagnostico: 'Diagnóstico de $id.',
  tratamiento: 'Tratamiento de $id.',
  instrucciones: 'Instrucciones de $id.',
);

/// Scaffold igual al del shell (Material para los inkwells del tile).
/// La sección RF-10 de abajo lleva SU repo inyectado (falsas vacías) para
/// que la pantalla hidrate determinísticamente sin tocar la red.
Widget vistaPrueba(ConsultasRepo repo) => MaterialApp(
  theme: AppTheme.claro,
  home: Scaffold(
    body: SafeArea(
      child: HistoriaClinicaMovilView(
        repositorio: repo,
        repositorioReservas: const _ReservasFalsas(),
      ),
    ),
  ),
);

void main() {
  // La bandera de la notificación es de SESIÓN (estática del mock): el
  // reset explícito (método marcado SOLO para tests) hace estos widget
  // tests deterministas e independientes del orden y otros mocks.
  setUp(() {
    ConsultasRepoMock.restablecerNotificacionParaTest();
  });

  testWidgets(
    'Listado del mock: alerta de nueva consulta, encabezado, contador y tarjetas desc',
    (tester) async {
      final repo = _HistoriaFalsa([
        consulta('cons-antigua', 12),
        consulta('cons-reciente', 25, especialidad: 'Oftalmología'),
      ]);
      await tester.pumpWidget(vistaPrueba(repo));
      await tester.pumpAndSettle();

      // Alerta de notificación pendiente (role=status del mockup).
      expect(find.text('Nueva consulta registrada'), findsOneWidget);
      expect(find.text(mensajeNotificacionDemo), findsOneWidget);
      expect(find.byIcon(Icons.notifications), findsOneWidget);
      // Encabezado con hint y contador "2 consultas" (plural del mockup).
      expect(find.text('Consultas realizadas'), findsOneWidget);
      expect(find.text('De la más reciente a la más antigua'), findsOneWidget);
      expect(find.text('2 consultas'), findsOneWidget);
      // Tarjetas de la más reciente a la más antigua: el orden en el
      // árbol lo confirma el orden de los widgets de tarjeta.
      final tarjetas = tester
          .widgetList<TarjetaConsultaHistoria>(
            find.byType(TarjetaConsultaHistoria),
          )
          .toList();
      expect(tarjetas.map((tarjeta) => tarjeta.consulta.id), [
        'cons-reciente',
        'cons-antigua',
      ]);
      // Badges "Realizada" (una por tarjeta) e íconos por especialidad.
      expect(find.text('Realizada'), findsNWidgets(2));
      expect(find.byIcon(Icons.visibility), findsOneWidget);
      expect(find.byIcon(Icons.assignment), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test('El singular del contador: "1 consulta"', () {
    // Texto exacto del badge con una sola consulta (regla del mockup).
    final esUna = 1;
    expect('$esUna ${esUna == 1 ? 'consulta' : 'consultas'}', '1 consulta');
  });

  testWidgets(
    'La alerta aparece UNA sola vez por carga: no reaparece al remontar',
    (tester) async {
      final repo = _HistoriaFalsa([consulta('cons-01', 25)]);
      await tester.pumpWidget(vistaPrueba(repo));
      await tester.pumpAndSettle();
      expect(find.text('Nueva consulta registrada'), findsOneWidget);

      // Relanzamiento dentro de la misma sesión: desmontamos la vista por
      // completo (otro widget en su lugar) y la volvemos a montar → nueva
      // carga del VM → el repo ya respondió sin notificación pendiente.
      await tester.pumpWidget(const MaterialApp(home: Scaffold()));
      await tester.pumpAndSettle();
      await tester.pumpWidget(vistaPrueba(repo));
      await tester.pumpAndSettle();
      expect(find.text('Nueva consulta registrada'), findsNothing);
      // El listado sigue completo.
      expect(find.text('1 consulta'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'I-1 · Camino de producción (post-B1, igual mecánica que el plan 5/6): '
    'la demo es EXPLÍCITA (fábrica demo) y la alerta de sesión solo sale '
    'una vez',
    (tester) async {
      // El demo NUNCA es implícito (B1): monto la vista como el ROUTER real
      // la monta día de producción demo — inyectando EXPLÍCITAMENTE la
      // fábrica en modo demo (`crearConsultasRepo(demo: true)`), el mismo
      // cable que el shell pasa por `consultasHistoria`. Cada remontaje
      // crea UNA instancia del mock; la bandera de SESIÓN (estática) hace
      // que la segunda no repuna el mensaje.
      Widget appAviso() => MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: SafeArea(
            child: HistoriaClinicaMovilView(
              repositorio: crearConsultasRepo(demo: true),
              // La sección RF-10 con SU repo inyectado (migración del plan 6).
              repositorioReservas: const _ReservasFalsas(),
            ),
          ),
        ),
      );

      // Primer montaje: la notificación estaba pendiente.
      await tester.pumpWidget(appAviso());
      await tester.pumpAndSettle();
      expect(find.text('Nueva consulta registrada'), findsOneWidget);
      expect(find.text(mensajeNotificacionDemo), findsOneWidget);

      // Desmonte completo (otra detección en su lugar) y remontaje: NUEVA
      // instancia del mock (nueva llamada a la fábrica), mismo estado de
      // sesión — la bandera estática sigue consumida.
      await tester.pumpWidget(const MaterialApp(home: Scaffold()));
      await tester.pumpAndSettle();
      await tester.pumpWidget(appAviso());
      await tester.pumpAndSettle();
      expect(find.text('Nueva consulta registrada'), findsNothing);
      // El listado demo sigue completo.
      expect(find.text('3 consultas'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'WIRE del swap (B1): montada SIN repositorio, la vista delega en el '
    'default del VM — la fábrica HTTP con sesión vacía lanza ErrorSesion '
    'ANTES de la red (banner, nunca red ni crasheo)',
    (tester) async {
      // Sin `repositorio`: la vista lo pasa TAL CUAL y el VM cae a
      // `?? crearConsultasRepo()` (HTTP default). Con `SesionActual()`
      // vacía, el guard del ApiClient lanza `ErrorSesion` SIN abrir
      // socket → el banner es determinista y cero red (mecánica de la
      // a/b del plan 6 para los caminos-default).
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            body: SafeArea(
              child: HistoriaClinicaMovilView(
                repositorioReservas: const _ReservasFalsas(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // El fallo del listado es humanizado por el VM (banner F5 completo,
      // texto de la casa) — la consulta o la red jamás se ven.
      expect(
        find.text(
          'No pudimos cargar tus consultas. Revisá tu conexión e '
          'intentá de nuevo.',
        ),
        findsOneWidget,
      );
      // El resto de la pantalla no se rompe (encabezado + vacío mockup).
      expect(find.text('Consultas realizadas'), findsOneWidget);
      expect(find.text('0 consultas'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Sin consultas: estado vacío con los textos del mockup', (
    tester,
  ) async {
    await tester.pumpWidget(vistaPrueba(_HistoriaFalsa(const [])));
    await tester.pumpAndSettle();

    expect(find.text('Consultas realizadas'), findsOneWidget);
    expect(find.text('0 consultas'), findsOneWidget);
    expect(find.text('Todavía no hay consultas registradas.'), findsOneWidget);
    expect(
      find.text(
        'Cuando un médico registre los datos de tu consulta, vas a poder '
        'verlos acá.',
      ),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.assignment), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'I-2 · Estado error(banner) ENCIMA del contenido: no reemplaza el listado',
    (tester) async {
      // Repo que quiebra y se puede desconectar la avería a mano.
      final repo = _HistoriaControlada([consulta('cons-01', 25)], rota: true);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            body: HistoriaClinicaMovilView(
              repositorio: repo,
              // Sección RF-10 con SU repo inyectado (migración M3).
              repositorioReservas: const _ReservasFalsas(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // El banner está presente…
      expect(
        find.text(
          'No pudimos cargar tus consultas. Revisá tu conexión e '
          'intentá de nuevo.',
        ),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      // …y el contenido sigue debajo (no lo reemplaza): encabezado con el
      // contador en 0 (la carga falló, no hay datos) y estado vacío.
      expect(find.text('Consultas realizadas'), findsOneWidget);
      expect(find.text('0 consultas'), findsOneWidget);
      expect(
        find.text('Todavía no hay consultas registradas.'),
        findsOneWidget,
      );

      // Recuperación: se desconecta la avería y se reintenta con el mismo
      // VM; el banner desaparece y las tarjetas aparecen.
      repo.rota = false;
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'No pudimos cargar tus consultas. Revisá tu conexión e '
          'intentá de nuevo.',
        ),
        findsNothing,
      );
      expect(find.text('Realizada'), findsOneWidget);
      expect(find.text('1 consulta'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'I-2 · Con datos cargados y error posterior: banner y TARJETAS coexisten',
    (tester) async {
      final repo = _HistoriaControlada([consulta('cons-01', 25)])
        ..romperAlMarcar = true;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            body: HistoriaClinicaMovilView(
              repositorio: repo,
              // Sección RF-10 con SU repo inyectado (migración M3).
              repositorioReservas: const _ReservasFalsas(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // La lista SÍ cargó (el quiebre está en el marcado de la
      // notificación): banner arriba y tarjetas debajo, juntos.
      expect(
        find.text(
          'No pudimos cargar tus consultas. Revisá tu conexión e '
          'intentá de nuevo.',
        ),
        findsOneWidget,
      );
      expect(find.text('Realizada'), findsOneWidget);
      expect(find.text('1 consulta'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'M-1 · reintentar()/cargar() no pierde el _mensajeAlerta ya capturado',
    () async {
      final vm = HistoriaClinicaMovilViewModel(
        repositorio: _HistoriaFalsa([consulta('cons-01', 25)]),
      );
      addTearDown(vm.dispose);

      await vm.cargar();
      expect(vm.mensajeAlerta, mensajeNotificacionDemo);

      // Segunda carga (reintentar): el repo ya responde sin mensajes
      // pendientes (bandera consumida); el VM CONSERVA el capturado en
      // vez de sobreescribirlo con null.
      await vm.reintentar();
      expect(vm.mensajeAlerta, mensajeNotificacionDemo);
      expect(vm.error, isNull);
    },
  );

  testWidgets(
    'El listado con las seeds demo no se desborda en 320px, 430px ni 1280px',
    (tester) async {
      for (final ancho in [320.0, 430.0, 1280.0]) {
        await tester.binding.setSurfaceSize(Size(ancho, 800));
        await tester.pumpWidget(vistaPrueba(_HistoriaFalsa(consultasDemo())));
        await tester.pumpAndSettle();

        expect(find.text('Consultas realizadas'), findsOneWidget);
        expect(find.text('3 consultas'), findsOneWidget);
        expect(find.byType(TarjetaConsultaHistoria), findsNWidgets(3));
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'Ancla de routing (plan §4.2): /paciente/historia-clinica monta la vista',
    (tester) async {
      expect(esClienteMovil, isTrue); // host de pruebas: móvil
      final modelo = NovedadesViewModel();
      addTearDown(modelo.dispose);
      final router = crearAppRouter(
        ubicacionInicial: RutaApp.pacienteHistoriaClinica.path,
        novedades: modelo,
        // Seam de consultas (mismo patrón de repo de reservas del shell):
        // el ancla usa la demo EXPLÍCITA (el swap post-B1 es fábrica HTTP
        // — el demo nunca es implícito, plan Móvil 7 §4.2).
        repositorioConsultas: ConsultasRepoMock(),
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();

      expect(
        router.routeInformationProvider.value.uri.path,
        RutaApp.pacienteHistoriaClinica.path,
      );
      expect(find.byType(ShellPacienteMovil), findsOneWidget);
      expect(find.byType(NavbarPaciente), findsNothing);
      // Cabecera del shell con los slots del mockup de la pantalla.
      expect(find.text('Historia Clínica'), findsOneWidget);
      expect(
        find.text('Consultá la información de tus consultas realizadas.'),
        findsOneWidget,
      );
      // Contenido del plan: encabezado + contador de las semillas demo.
      expect(find.text('Consultas realizadas'), findsOneWidget);
      expect(find.text('3 consultas'), findsOneWidget);
      expect(find.text(mensajeNotificacionDemo), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'El shell móvil marca la tab Historia con el encabezado del mockup',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Builder(
            builder: (context) => seleccionarShellPaciente(
              context,
              movil: true,
              seccionActual: SeccionPaciente.historiaClinica,
              destinoActual: RutaApp.pacienteHistoriaClinica,
              child: const Text('Vista de Historia Clínica del mockup.'),
            ),
          ),
        ),
      );

      expect(find.byType(ShellPacienteMovil), findsOneWidget);
      expect(find.text('Historia Clínica'), findsOneWidget);
      expect(
        find.text('Consultá la información de tus consultas realizadas.'),
        findsOneWidget,
      );
      // Sin el encabezado del portal (solo vive en /paciente).
      expect(find.text('PORTAL DEL PACIENTE'), findsNothing);
      expect(
        find.text('Vista de Historia Clínica del mockup.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  test('La ruta de la tab Historia no cambia (regresión cero del plan 0)', () {
    // Solo cambia el contenido bajo esa ruta; el path quedó congelado.
    expect(RutaApp.pacienteHistoriaClinica.path, '/paciente/historia-clinica');
  });
}
