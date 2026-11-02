import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:medisync/data/repositories/datos_demo_disponibilidad.dart';
import 'package:medisync/data/repositories/datos_demo_paciente.dart';
import 'package:medisync/data/repositories/datos_demo_turnos.dart';
import 'package:medisync/data/repositories/reserva_repo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/disponibilidad.dart';
import 'package:medisync/domain/models/reserva_paciente.dart';
import 'package:medisync/domain/models/turno.dart' show DiaSemana;
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/movil/reservar_orden/componentes/acordeon_horarios_movil.dart';
import 'package:medisync/ui/paciente/movil/reservar_orden/componentes/tarjeta_medico_movil.dart';
import 'package:medisync/ui/paciente/movil/reservar_orden/reservar_orden_movil_view.dart';

/// Repo de CREACIÓN falso: éxito (reserva derivada del horario), rechazo
/// con el error del contrato o futuro pendiente (doble envío). CERO
/// llamadas esperadas = la validación va por delante del repo.
class _RepoCreacion implements ReservaRepo {
  _RepoCreacion({this.rechazo, this.pendiente});

  final Exception? rechazo;
  final Completer<ReservaPaciente>? pendiente;

  int llamadas = 0;
  String? pacienteIdRecibido;
  HorarioDisponible? horarioRecibido;

  @override
  Future<ReservaPaciente> reservarHorario({
    required String pacienteId,
    required HorarioDisponible horario,
  }) {
    llamadas++;
    pacienteIdRecibido = pacienteId;
    horarioRecibido = horario;
    final rechazoLocal = rechazo;
    if (rechazoLocal != null) throw rechazoLocal;
    final pendienteLocal = pendiente;
    return pendienteLocal != null
        ? pendienteLocal.future
        : Future.value(_reservaDelRepo(horario));
  }

  @override
  Future<List<ReservaPaciente>> obtenerReservasPaciente(String pacienteId) async =>
      const [];
}

ReservaPaciente _reservaDelRepo(HorarioDisponible horario) => ReservaPaciente(
  id: 'MS-C0DE0A50',
  turnoId: horario.turnoId,
  pacienteId: pacienteDemoId,
  medico: 'Dr. Orlando Fernández',
  especialidad: 'Terapia',
  consultorio: 'Consultorio 3',
  fecha: horario.fechaHora,
  numero: horario.numero,
);

/// Router mínimo de prueba (mismo contorno que los tests del plan 0): la
/// vista vive en un `Scaffold` propio y el gancho `alConfirmar` queda a la
/// vista del test — la pantalla de confirmación es parte del M4.
GoRouter _routerWizard({
  required ReservaRepo repo,
  DisponibilidadDemo? disponibilidad,
  void Function(ReservaPaciente)? alConfirmar,
}) =>
    GoRouter(
  initialLocation: RutaApp.pacienteReservarOrden.path,
  routes: [
    GoRoute(
      path: RutaApp.pacienteReservarOrden.path,
      name: RutaApp.pacienteReservarOrden.name,
      builder: (_, _) => Scaffold(
        body: SafeArea(
          child: ReservarOrdenMovilView(
            repositorio: repo,
            disponibilidad: disponibilidad,
            alConfirmar: alConfirmar,
          ),
        ),
      ),
    ),
  ],
);

/// Rellena la cascada demo hasta el chip [hora]: Terapia → Dr. Orlando
/// Fernández → acordeón del primer día → chip.
Future<void> elegirDemo(
  WidgetTester tester, {
  String hora = '09:00',
}) async {
  await tester.tap(find.byKey(const ValueKey('selector-especialidad')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Terapia').last);
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('Dr. Orlando Fernández'));
  await tester.tap(find.text('Dr. Orlando Fernández'));
  await tester.pumpAndSettle();
  await tester.ensureVisible(
    find.text('Miércoles 4 de noviembre · 11 horarios'),
  );
  await tester.tap(find.text('Miércoles 4 de noviembre · 11 horarios'));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text(hora));
  await tester.tap(find.text(hora));
  await tester.pumpAndSettle();
}

Finder get _botonConfirmar =>
    find.widgetWithText(FilledButton, 'Confirmar Reserva');

/// Repo del Fix review F5: primer envío feliz; los siguientes lanzan el
/// 409 del contrato para verificar que el banner de éxito no conviva.
class _RepoExitoLuegoConflicto implements ReservaRepo {
  int llamadas = 0;

  @override
  Future<ReservaPaciente> reservarHorario({
    required String pacienteId,
    required HorarioDisponible horario,
  }) async {
    llamadas++;
    if (llamadas > 1) {
      throw const ErrorConflicto(
        'La hora seleccionada ya no está disponible para esa fecha.',
        409,
      );
    }
    return _reservaDelRepo(horario);
  }

  @override
  Future<List<ReservaPaciente>> obtenerReservasPaciente(String pacienteId) async =>
      const [];
}

void main() {
  final ahoraFija = DateTime(2026, 11, 1, 8);
  DisponibilidadDemo disponibilidadFija() =>
      DisponibilidadDemo(ahora: () => ahoraFija);

  testWidgets('Render inicial: selector y confirmar sin cascada abierta',
      (tester) async {
    final router = _routerWizard(
      repo: _RepoCreacion(),
      disponibilidad: disponibilidadFija(),
    );
    addTearDown(router.dispose);
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();

    expect(find.text('Seleccionar especialidad'), findsOneWidget);
    // La cascada no abrió ninguna sección todavía.
    expect(find.text('Médico'), findsNothing);
    expect(find.text('Horarios disponibles'), findsNothing);
    expect(find.text('Confirmar Reserva'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Paso 2 · elegir especialidad muestra los médicos ordenados '
      'con su próximo disponible', (tester) async {
    final router = _routerWizard(
      repo: _RepoCreacion(),
      disponibilidad: disponibilidadFija(),
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('selector-especialidad')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapia').last);
    await tester.pumpAndSettle();

    // Médicos derivados de los turnos demo, ordenados por próximo: el Dr.
    // Fernández arranca el miércoles 4/11 a las 09:00 y Benítez el jueves
    // 5/11 a las 08:00.
    expect(find.text('Dr. Orlando Fernández'), findsOneWidget);
    await tester.ensureVisible(find.text('Dr. Felipe Benítez'));
    expect(find.text('Dr. Felipe Benítez'), findsOneWidget);
    final arriba = tester.getTopLeft(find.text('Dr. Orlando Fernández')).dy;
    final abajo = tester.getTopLeft(find.text('Dr. Felipe Benítez')).dy;
    expect(arriba, lessThan(abajo));
    // Líneas del mockup: «Próximo disponible: …» + meta de consultorios.
    expect(
      find.text('Próximo disponible: Miércoles 4 de noviembre · 09:00 h'),
      findsOneWidget,
    );
    expect(find.text('Consultorio 3 · 46 horarios libres'), findsOneWidget);
    expect(
      find.text('Próximo disponible: Jueves 5 de noviembre · 08:00 h'),
      findsOneWidget,
    );
    expect(find.text('Consultorio 2 · 64 horarios libres'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Paso 3 · elegir médico muestra las fechas («Horarios '
      'disponibles») y el check en la tarjeta elegida', (tester) async {
    final router = _routerWizard(
      repo: _RepoCreacion(),
      disponibilidad: disponibilidadFija(),
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('selector-especialidad')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapia').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Dr. Orlando Fernández'));
    await tester.tap(find.text('Dr. Orlando Fernández'));
    await tester.pumpAndSettle();

    expect(find.text('Horarios disponibles'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    // El check vive en la tarjeta DEL ELEGIDO (resto sin check).
    final tarjetaElegida =
        find
            .byType(TarjetaMedicoMovil)
            .evaluate()
            .map((elemento) => elemento.widget as TarjetaMedicoMovil)
            .where((tarjeta) => tarjeta.seleccionado)
            .single;
    expect(tarjetaElegida.medico.nombre, 'Dr. Orlando Fernández');
    // Acordeón del primer día: 12 números del turno menos la franja del
    // seed MS-74921 (número 7, 10:30).
    expect(
      find.text('Miércoles 4 de noviembre · 11 horarios'),
      findsOneWidget,
    );
    await tester.ensureVisible(
      find.text('Miércoles 11 de noviembre · 11 horarios'),
    );
    expect(
      find.text('Miércoles 11 de noviembre · 11 horarios'),
      findsOneWidget,
    );
    await tester.ensureVisible(
      find.text('Miércoles 25 de noviembre · 12 horarios'),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Cascada en avance: nueva especialidad borra médico, horario '
      'y resumen', (tester) async {
    final router = _routerWizard(
      repo: _RepoCreacion(),
      disponibilidad: disponibilidadFija(),
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();
    await elegirDemo(tester);

    // Estado intermedio: resumen conforme al slot elegido.
    expect(
      find.text('Miércoles 4 de noviembre de 2026, 09:00'),
      findsOneWidget,
    );

    // El selector volvió a lo alto de la página ante el scroll de la demo.
    await tester.ensureVisible(find.byKey(const ValueKey('selector-especialidad')));
    await tester.tap(find.byKey(const ValueKey('selector-especialidad')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pediatría').last);
    await tester.pumpAndSettle();

    // Reset del mockup: médico/horario ya no valen; hay médicos nuevos.
    expect(find.text('Dr. Orlando Fernández'), findsNothing);
    expect(find.text('Horarios disponibles'), findsNothing);
    expect(
      find.text('Miércoles 4 de noviembre de 2026, 09:00'),
      findsNothing,
    );
    expect(find.text('Fecha y horario elegidos'), findsNothing);
    expect(find.text('Dr. Enrique Ramírez'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Acordeón y chips: abrir, elegir hora y cambiarla (selección '
      'única actualiza badge y resumen)', (tester) async {
    final router = _routerWizard(
      repo: _RepoCreacion(),
      disponibilidad: disponibilidadFija(),
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();
    await elegirDemo(tester);

    // Con horario seleccionado: badge, resumen y tarjeta del día marcada.
    expect(find.text('4 de noviembre de 2026, 09:00'), findsOneWidget);
    expect(
      find.text('Miércoles 4 de noviembre de 2026, 09:00'),
      findsOneWidget,
    );
    final acordeones =
        find
            .byType(AcordeonHorariosMovil)
            .evaluate()
            .map((elemento) => elemento.widget as AcordeonHorariosMovil)
            .where((acordeon) => acordeon.horarioElegido != null);
    expect(acordeones, isNotEmpty);

    // Cambiar de hora pisa la selección anterior (aria-pressed del mock).
    await tester.ensureVisible(find.text('09:15'));
    await tester.tap(find.text('09:15'));
    await tester.pumpAndSettle();

    expect(find.text('4 de noviembre de 2026, 09:15'), findsOneWidget);
    expect(
      find.text('Miércoles 4 de noviembre de 2026, 09:15'),
      findsOneWidget,
    );
    expect(
      find.text('Miércoles 4 de noviembre de 2026, 09:00'),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Médico sin disponibilidad: leyenda del mock sin acordeones',
      (tester) async {
    // Ambos turnos suspendidos DESDE HOY: nada reservable en 28 días.
    final router = _routerWizard(
      repo: _RepoCreacion(),
      disponibilidad: DisponibilidadDemo(
        turnos: [
          const TurnoDemo(
            id: 'turno-y',
            diaSemana: DiaSemana.MARTES,
            horaInicio: '09:00',
            horaFin: '12:00',
            medico: 'Dr. Orlando Fernández',
            especialidad: 'Terapia',
            consultorio: 'Consultorio 3',
            maxNumeros: 8,
          ),
          const TurnoDemo(
            id: 'turno-x',
            diaSemana: DiaSemana.MIERCOLES,
            horaInicio: '09:00',
            horaFin: '12:00',
            medico: 'Dr. Felipe Benítez',
            especialidad: 'Terapia',
            consultorio: 'Consultorio 2',
            maxNumeros: 8,
          ),
        ]
            .map((turno) => TurnoDemo(
                  id: turno.id,
                  diaSemana: turno.diaSemana,
                  horaInicio: turno.horaInicio,
                  horaFin: turno.horaFin,
                  medico: turno.medico,
                  especialidad: turno.especialidad,
                  consultorio: turno.consultorio,
                  maxNumeros: turno.maxNumeros,
                  suspension: SuspensionTurnoDemo(
                    desde: DateTime(2026, 11, 1),
                  ),
                ))
            .toList(),
        ocupadas: const [],
        ahora: () => ahoraFija,
      ),
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('selector-especialidad')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapia').last);
    await tester.pumpAndSettle();

    expect(
      find.text('Sin disponibilidad en las próximas cuatro semanas'),
      findsNWidgets(2),
    );
    expect(find.text('Horarios disponibles'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Agrupación por consultorio: hint de consultorio cuando el '
      'día trae más de un grupo', (tester) async {
    final router = _routerWizard(
      repo: _RepoCreacion(),
      disponibilidad: DisponibilidadDemo(
        turnos: const [
          TurnoDemo(
            id: 'turno-z1',
            diaSemana: DiaSemana.LUNES,
            horaInicio: '08:00',
            horaFin: '10:00',
            medico: 'Dra. Sofía Castro',
            especialidad: 'Psicología',
            consultorio: 'Consultorio 2',
            maxNumeros: 4,
          ),
          TurnoDemo(
            id: 'turno-z2',
            diaSemana: DiaSemana.LUNES,
            horaInicio: '09:00',
            horaFin: '11:00',
            medico: 'Dra. Sofía Castro',
            especialidad: 'Psicología',
            consultorio: 'Consultorio 5',
            maxNumeros: 4,
          ),
        ],
        ocupadas: const [],
        ahora: () => ahoraFija,
      ),
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('selector-especialidad')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Psicología').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Dra. Sofía Castro'));
    await tester.tap(find.text('Dra. Sofía Castro'));
    await tester.pumpAndSettle();

    // Los turnos del lunes en dos consultorios se unen en UNA fecha.
    expect(find.text('Lunes 2 de noviembre · 8 horarios'), findsOneWidget);
    await tester.tap(find.text('Lunes 2 de noviembre · 8 horarios'));
    await tester.pumpAndSettle();
    expect(find.text('Consultorio 2'), findsOneWidget);
    expect(find.text('Consultorio 5'), findsOneWidget);
    // Horas asc dentro de cada grupo (el 09:00 aparece en los dos).
    expect(find.text('08:00'), findsOneWidget);
    expect(find.text('09:00'), findsNWidgets(2));
    expect(find.text('10:30'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Submit sin selección: banner del mockup y CERO llamadas',
      (tester) async {
    final repo = _RepoCreacion();
    final router = _routerWizard(
      repo: repo,
      disponibilidad: disponibilidadFija(),
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(_botonConfirmar);
    await tester.tap(_botonConfirmar);
    await tester.pumpAndSettle();

    // Texto EXACTO del mockup y el repositorio sin toquetearse.
    expect(
      find.text(
        'Seleccioná especialidad, médico y horario para confirmar la reserva.',
      ),
      findsOneWidget,
    );
    expect(repo.llamadas, 0);
  });

  testWidgets('Submit feliz: el repo recibe paciente demo y horario '
      'elegidos y la vista entrega la reserva por callback', (tester) async {
    ReservaPaciente? entregada;
    final repo = _RepoCreacion();
    final router = _routerWizard(
      repo: repo,
      disponibilidad: disponibilidadFija(),
      alConfirmar: (reserva) => entregada = reserva,
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();
    await elegirDemo(tester);

    await tester.ensureVisible(_botonConfirmar);
    await tester.tap(_botonConfirmar);
    await tester.pumpAndSettle();

    expect(repo.llamadas, 1);
    expect(repo.pacienteIdRecibido, pacienteDemoId);
    expect(repo.horarioRecibido!.turnoId, 'turno-1');
    expect(repo.horarioRecibido!.numero, 1);
    expect(repo.horarioRecibido!.hora, '09:00');
    expect(entregada!.id, 'MS-C0DE0A50');
    expect(entregada!.fecha, DateTime(2026, 11, 4, 9, 0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Doble envío: botón deshabilitado mientras va el alta',
      (tester) async {
    final pendiente = Completer<ReservaPaciente>();
    var entregas = 0;
    final repo = _RepoCreacion(pendiente: pendiente);
    final router = _routerWizard(
      repo: repo,
      disponibilidad: disponibilidadFija(),
      alConfirmar: (_) => entregas++,
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();
    await elegirDemo(tester);

    await tester.ensureVisible(_botonConfirmar);
    await tester.tap(_botonConfirmar);
    await tester.pump(); // un frame: el alta sigue pendiente
    expect(repo.llamadas, 1);
    expect(entregas, 0);
    expect(tester.widget<FilledButton>(_botonConfirmar).onPressed, isNull);

    pendiente.complete(_reservaDelRepo(repo.horarioRecibido!));
    await tester.pumpAndSettle();

    // Una única entrega y el botón desbloqueado.
    expect(entregas, 1);
    expect(tester.widget<FilledButton>(_botonConfirmar).onPressed, isNotNull);
  });

  testWidgets('409: banner con mensajeDeBackend, horario limpio y chips de '
      'nuevo disponibles', (tester) async {
    final repo = _RepoCreacion(
      rechazo: const ErrorConflicto(
        'La hora seleccionada ya no está disponible para esa fecha.',
        409,
      ),
    );
    final router = _routerWizard(
      repo: repo,
      disponibilidad: disponibilidadFija(),
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();
    await elegirDemo(tester);

    await tester.ensureVisible(_botonConfirmar);
    await tester.tap(_botonConfirmar);
    await tester.pumpAndSettle();

    expect(
      find.text('La hora seleccionada ya no está disponible para esa fecha.'),
      findsOneWidget,
    );
    // La elección se descarta: el resumen desaparece.
    expect(find.text('Fecha y horario elegidos'), findsNothing);
    // La agenda sigue servida (re-render post-409) y el botón vuelve.
    expect(
      find.text('Miércoles 4 de noviembre · 11 horarios'),
      findsOneWidget,
    );
    expect(
      tester.widget<FilledButton>(_botonConfirmar).onPressed,
      isNotNull,
    );
    expect(repo.llamadas, 1);
  });

  testWidgets('404: banner con el detalle del contrato', (tester) async {
    final repo = _RepoCreacion(
      rechazo: const ErrorNoEncontrado(
        'El turno no está disponible para la fecha indicada.',
        404,
      ),
    );
    final router = _routerWizard(
      repo: repo,
      disponibilidad: disponibilidadFija(),
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();
    await elegirDemo(tester);

    await tester.ensureVisible(_botonConfirmar);
    await tester.tap(_botonConfirmar);
    await tester.pumpAndSettle();

    expect(
      find.text('El turno no está disponible para la fecha indicada.'),
      findsOneWidget,
    );
    expect(
      tester.widget<FilledButton>(_botonConfirmar).onPressed,
      isNotNull,
    );
    expect(repo.llamadas, 1);
  });

  testWidgets(
    'Fix review F5: el banner de éxito del fallback NO convive con el error '
    'de un nuevo envío',
    (tester) async {
      final repo = _RepoExitoLuegoConflicto();
      final router = _routerWizard(repo: repo, disponibilidad: disponibilidadFija());
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();
      await elegirDemo(tester);

      // Primer envío feliz SIN alConfirmar → banner de éxito del fallback.
      await tester.ensureVisible(_botonConfirmar);
      await tester.tap(_botonConfirmar);
      await tester.pumpAndSettle();
      expect(find.text('Reserva MS-C0DE0A50 confirmada.'), findsOneWidget);

      // Segundo envío (la selección sigue en el VM): el banner de éxito se
      // limpia al (re)enviar y aparece SOLO el banner del error del 409.
      await tester.ensureVisible(_botonConfirmar);
      await tester.tap(_botonConfirmar);
      await tester.pumpAndSettle();

      expect(find.text('Reserva MS-C0DE0A50 confirmada.'), findsNothing);
      expect(
        find.text('La hora seleccionada ya no está disponible para esa fecha.'),
        findsOneWidget,
      );
      // El error no consumió llamadas extra del repo (2 en total).
      expect(repo.llamadas, 2);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('El wizard demo completo no se desborda en 320 y 430',
      (tester) async {
    for (final ancho in [320.0, 430.0]) {
      await tester.binding.setSurfaceSize(Size(ancho, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final router = _routerWizard(
        repo: _RepoCreacion(),
        disponibilidad: disponibilidadFija(),
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();
      await elegirDemo(tester);
      // Cascada completa desplegada con chips: sin overflows.
      expect(tester.takeException(), isNull);
    }
  });
}
