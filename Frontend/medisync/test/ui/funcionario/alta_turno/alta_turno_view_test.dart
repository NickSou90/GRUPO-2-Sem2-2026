import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/data/repositories/turno_repo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/preview_suspension.dart';
import 'package:medisync/domain/models/turno.dart';
import 'package:medisync/ui/componentes/campo_selector.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/funcionario/alta_turno/alta_turno_view.dart';
import 'package:medisync/ui/funcionario/alta_turno/alta_turno_view_model.dart';
import 'package:medisync/ui/funcionario/componentes/navbar_funcionario.dart';

/// Repo de prueba: datos de catálogo fijos, resultado del alta configurable
/// y contadores de llamadas (los tests no hacen red).
class _TurnoRepoDePrueba implements TurnoRepo {
  _TurnoRepoDePrueba({this.errorDatos, this.errorCrear});

  final Object? errorDatos;
  final Object? errorCrear;
  Turno? exitoCrear;

  int llamadasDatos = 0;
  int llamadasCrear = 0;

  // Última petición de alta recibida (los tests verifican la conversión
  // de horas a `HH:mm:ss` y los 7 datos).
  ({DiaSemana diaSemana, String horaInicio, String horaFin, int medicoId,
          int especialidadId, int consultorioId, int capacidadMaxima})?
      altaRecibida;

  DatosFormularioAlta obtenerDatos() => DatosFormularioAlta.fromJson(const {
        'especialidades': [
          {'id': 1, 'nombre': 'Terapia', 'requierePase': false},
          {'id': 2, 'nombre': 'Pediatría', 'requierePase': false},
          {'id': 3, 'nombre': 'Psicología', 'requierePase': false},
        ],
        'consultorios': [
          {'id': 10, 'numero': 2, 'piso': 1, 'ubicacion': 'Planta baja'},
        ],
        'medicos': [
          {
            'id': 17,
            'nombre': 'Orlando',
            'apellido': 'Fernández',
            'perfil': 'MEDICO',
            'especialidadId': 1,
          },
          {
            'id': 18,
            'nombre': 'María',
            'apellido': 'Ortega',
            'perfil': 'MEDICO',
            'especialidadId': 2,
          },
          {
            'id': 19,
            'nombre': 'Sofía',
            'apellido': 'Castro',
            'perfil': 'MEDICO',
            'especialidadId': 2,
          },
        ],
      });

  @override
  Future<DatosFormularioAlta> obtenerDatosFormularioAlta() async {
    llamadasDatos++;
    if (errorDatos != null) throw errorDatos!;
    return obtenerDatos();
  }

  @override
  Future<Turno> crearTurno({
    required DiaSemana diaSemana,
    required String horaInicio,
    required String horaFin,
    required int medicoId,
    required int especialidadId,
    required int consultorioId,
    required int capacidadMaxima,
  }) async {
    llamadasCrear++;
    altaRecibida = (
      diaSemana: diaSemana,
      horaInicio: horaInicio,
      horaFin: horaFin,
      medicoId: medicoId,
      especialidadId: especialidadId,
      consultorioId: consultorioId,
      capacidadMaxima: capacidadMaxima,
    );
    if (errorCrear != null) throw errorCrear!;
    return exitoCrear ??
        Turno.fromJson({
          'id': 51,
          'diaSemana': diaSemana.name,
          'horaInicio': horaInicio,
          'horaFin': horaFin,
          'medicoId': medicoId,
          'especialidadId': especialidadId,
          'consultorioId': consultorioId,
          'capacidadMaxima': capacidadMaxima,
          'estado': 'DISPONIBLE',
        });
  }

  @override
  Future<List<Turno>> listarTurnos({
    int? consultorioId,
    int? especialidadId,
    EstadoTurno? estado,
    int? page,
    int? size,
  }) =>
      throw UnimplementedError();

  @override
  Future<PreviewSuspension> previsualizarSuspension({
    required int turnoId,
    required TipoSuspension tipo,
  }) =>
      throw UnimplementedError();

  @override
  Future<Turno> confirmarSuspension({
    required int turnoId,
    required TipoSuspension tipo,
    required String fechaEnVigorConfirmada,
  }) =>
      throw UnimplementedError();

  @override
  Future<Turno> habilitarTurno({
    required int turnoId,
    required DiaSemana diaSemana,
    required String horaInicio,
    required String horaFin,
  }) =>
      throw UnimplementedError();
}

_TurnoRepoDePrueba _repoExitoso() {
  final repo = _TurnoRepoDePrueba();
  repo.exitoCrear = Turno.fromJson(const {
    'id': 51,
    'diaSemana': 'MARTES',
    'horaInicio': '09:00:00',
    'horaFin': '12:00:00',
    'medicoId': 18,
    'especialidadId': 2,
    'consultorioId': 10,
    'capacidadMaxima': 8,
    'estado': 'DISPONIBLE',
  });
  return repo;
}

/// Accede al ViewModel de la vista para inyectar el TimeOfDay del picker
/// (los menús nativos de hora no se conducen cómodamente desde el tester).
AltaTurnoViewModel _modeloDe(WidgetTester tester) =>
    (tester.state<State<AltaTurnoView>>(find.byType(AltaTurnoView)) as dynamic)
        .modelo as AltaTurnoViewModel;

Future<void> _pumpVista(WidgetTester tester, TurnoRepo repo) async {
  await tester.binding.setSurfaceSize(const Size(1280, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.claro,
      home: AltaTurnoView(repositorio: repo),
    ),
  );
  await tester.pumpAndSettle();
}

CampoSelector<T> _selector<T>(WidgetTester tester, String etiqueta) {
  return tester.widget<CampoSelector<T>>(find.byWidgetPredicate((widget) =>
      widget is CampoSelector<T> && widget.etiqueta == etiqueta));
}

/// Abre el menú del select y elige la opción con el texto exacto.
Future<void> _elegir(WidgetTester tester, String etiqueta, String texto) async {
  final selector = find.byWidgetPredicate((widget) =>
      widget is DropdownButtonFormField && widget.decoration.labelText == etiqueta);
  await tester.tap(selector);
  await tester.pumpAndSettle();
  await tester.tap(find.text(texto).last);
  await tester.pumpAndSettle();
}

/// Completa día, especialidad, médico y consultorio por el menú de cada
/// select; capacidad por el campo de texto y horas directamente en el VM.
Future<void> _completarFormulario(
  WidgetTester tester, {
  required String dia,
  required String especialidad,
  required String medico,
  required int capacidad,
}) async {
  await _elegir(tester, 'Día de la semana', dia);
  await _elegir(tester, 'Especialidad', especialidad);
  final medicoSelector = _selector<int>(tester, 'Médico');
  if (medicoSelector.onChanged != null) {
    await _elegir(tester, 'Médico', medico);
  }
  await _elegir(tester, 'Consultorio', 'Planta baja');
  await tester.enterText(find.byKey(const Key('campo-capacidad')), '$capacidad');
}

Future<void> _pulsarAlta(WidgetTester tester) async {
  await tester.tap(find.text('Dar de alta turno'));
  await tester.pumpAndSettle();
}

void main() {
  group('Alta de turno · validación preventiva (paso 4.1A)', () {
    testWidgets('con el formulario vacío muestra el banner del mock y no llama a la API',
        (tester) async {
      final repo = _TurnoRepoDePrueba();
      await _pumpVista(tester, repo);

      await _pulsarAlta(tester);

      expect(find.text(TextosAltaTurno.bannerValidacion), findsOneWidget);
      expect(find.text('Completa los campos, indica un horario de fin posterior al inicio y entre 1 y 100 números.'), findsOneWidget);
      expect(repo.llamadasCrear, 0);
    });

    testWidgets('dos horas iguales son inválidas: banner y sin llamada', (tester) async {
      final repo = _TurnoRepoDePrueba();
      await _pumpVista(tester, repo);
      final modelo = _modeloDe(tester);
      modelo.seleccionarHoraInicio(const TimeOfDay(hour: 12, minute: 0));
      modelo.seleccionarHoraFin(const TimeOfDay(hour: 12, minute: 0));

      await _completarFormulario(
        tester,
        dia: 'Martes',
        especialidad: 'Pediatría',
        medico: 'María Ortega',
        capacidad: 8,
      );
      await _pulsarAlta(tester);

      expect(find.text(TextosAltaTurno.bannerValidacion), findsOneWidget);
      expect(repo.llamadasCrear, 0);
    });

    testWidgets('capacidad fuera de 1..100: banner y sin llamada (0 y 101)',
        (tester) async {
      for (final capacidad in [0, 101]) {
        final repo = _TurnoRepoDePrueba();
        await _pumpVista(tester, repo);
        final modelo = _modeloDe(tester);
        modelo.seleccionarHoraInicio(const TimeOfDay(hour: 9, minute: 0));
        modelo.seleccionarHoraFin(const TimeOfDay(hour: 12, minute: 0));

        await _completarFormulario(
          tester,
          dia: 'Martes',
          especialidad: 'Pediatría',
          medico: 'María Ortega',
          capacidad: capacidad,
        );
        await _pulsarAlta(tester);

        expect(find.text(TextosAltaTurno.bannerValidacion), findsOneWidget);
        expect(repo.llamadasCrear, 0,
            reason: 'capacidad $capacidad no debe llegar al backend');
      }
    });
  });

  group('Alta de turno · cascada especialidad → médico', () {
    testWidgets('sin especialidad el médico está deshabilitado con el placeholder del mock',
        (tester) async {
      final repo = _TurnoRepoDePrueba();
      await _pumpVista(tester, repo);

      final medico = _selector<int>(tester, 'Médico');
      expect(medico.onChanged, isNull);
      // El widget del select no trae el hint: el campo muestra el placeholder
      // del mock «Selecciona una especialidad primero».
      expect(find.text('Selecciona una especialidad primero'), findsOneWidget);
    });

    testWidgets('con especialidad con médicos habilita y filtra por especialidadId',
        (tester) async {
      final repo = _TurnoRepoDePrueba();
      await _pumpVista(tester, repo);

      await _elegir(tester, 'Especialidad', 'Pediatría');

      final medico = _selector<int>(tester, 'Médico');
      expect(medico.onChanged, isNotNull);
      expect(medico.items.map((item) => item.valor), [18, 19]);
      expect(medico.ayuda, isNull);
    });

    testWidgets('especialidad sin médicos muestra la ayuda del mock y sigue deshabilitado',
        (tester) async {
      final repo = _TurnoRepoDePrueba();
      await _pumpVista(tester, repo);

      await _elegir(tester, 'Especialidad', 'Psicología');

      final medico = _selector<int>(tester, 'Médico');
      expect(medico.onChanged, isNull);
      expect(find.text('No hay médicos registrados para esta especialidad.'), findsOneWidget);
    });
  });

  group('Alta de turno · éxito (201) y sección «Turno registrado»', () {
    testWidgets('el 201 muestra el resumen del mock, limpia el formulario y fija el banner',
        (tester) async {
      final repo = _repoExitoso();
      await _pumpVista(tester, repo);
      final modelo = _modeloDe(tester);
      modelo.seleccionarHoraInicio(const TimeOfDay(hour: 9, minute: 0));
      modelo.seleccionarHoraFin(const TimeOfDay(hour: 12, minute: 0));

      await _completarFormulario(
        tester,
        dia: 'Martes',
        especialidad: 'Pediatría',
        medico: 'María Ortega',
        capacidad: 8,
      );
      await _pulsarAlta(tester);

      // La llamada transporta las horas en HH:mm:ss y los 7 datos.
      expect(repo.llamadasCrear, 1);
      expect(repo.altaRecibida!.diaSemana, DiaSemana.MARTES);
      expect(repo.altaRecibida!.horaInicio, '09:00:00');
      expect(repo.altaRecibida!.horaFin, '12:00:00');
      expect(repo.altaRecibida!.medicoId, 18);
      expect(repo.altaRecibida!.especialidadId, 2);
      expect(repo.altaRecibida!.consultorioId, 10);
      expect(repo.altaRecibida!.capacidadMaxima, 8);

      // Banner de éxito («Ya está disponible para reservar órdenes.»).
      expect(find.text(TextosAltaTurno.bannerExito), findsOneWidget);

      // Sección de éxito con los 6 pares del mock-up.
      expect(find.text('Turno registrado'), findsOneWidget);
      expect(find.text('Día'), findsOneWidget);
      expect(find.text('Martes'), findsOneWidget); // solo el resumen (form limpio)
      expect(find.text('Horario'), findsOneWidget);
      expect(find.text('09:00 a 12:00'), findsOneWidget);
      expect(find.text('Médico'), findsWidgets); // etiqueta del formulario + par
      expect(find.text('María Ortega'), findsOneWidget);
      expect(find.text('Consultorio'), findsWidgets);
      expect(find.text('Planta baja'), findsOneWidget);
      expect(find.text('Números disponibles'), findsOneWidget);
      expect(find.text('8'), findsOneWidget);
      expect(find.text('Especialidad'), findsWidgets);
      expect(find.text('Pediatría'), findsOneWidget);

      // «Ver turnos de atención» deshabilitado hasta el merge del CU 4.2.
      final verTurnos = find.widgetWithText(OutlinedButton, 'Ver turnos de atención');
      expect(verTurnos, findsOneWidget);
      final boton = tester.widget<OutlinedButton>(verTurnos);
      expect(boton.onPressed, isNull);

      // Formulario limpio (mock: form.reset()).
      expect(find.text('Seleccionar día'), findsOneWidget);
      expect(find.text('Seleccionar especialidad'), findsOneWidget);
      expect(_modeloDe(tester).horaInicio, isNull);
    });

    testWidgets('el botón «Limpiar» reinicia el formulario y oculta la sección de éxito',
        (tester) async {
      final repo = _repoExitoso();
      await _pumpVista(tester, repo);
      final modelo = _modeloDe(tester);
      modelo.seleccionarHoraInicio(const TimeOfDay(hour: 9, minute: 0));
      modelo.seleccionarHoraFin(const TimeOfDay(hour: 12, minute: 0));

      await _completarFormulario(
        tester,
        dia: 'Martes',
        especialidad: 'Pediatría',
        medico: 'María Ortega',
        capacidad: 8,
      );
      await _pulsarAlta(tester);
      expect(find.text('Turno registrado'), findsOneWidget);

      await tester.tap(find.text('Limpiar'));
      await tester.pumpAndSettle();

      expect(find.text('Turno registrado'), findsNothing);
      expect(find.text(TextosAltaTurno.bannerExito), findsNothing);
      final medico = _selector<int>(tester, 'Médico');
      expect(medico.onChanged, isNull, reason: 're-deshabilita el médico');
    });
  });

  group('Alta de turno · manejo del 409 (RN-03, paso 5.1A–5.3A)', () {
    testWidgets('el conflicto muestra el mensaje del backend y conserva lo escrito',
        (tester) async {
      final repo = _TurnoRepoDePrueba(
        errorCrear: const ErrorConflicto(
          'El consultorio 2 ya tiene un turno el Martes de 09:00 a 12:00.',
        ),
      );
      await _pumpVista(tester, repo);
      final modelo = _modeloDe(tester);
      modelo.seleccionarHoraInicio(const TimeOfDay(hour: 9, minute: 0));
      modelo.seleccionarHoraFin(const TimeOfDay(hour: 12, minute: 0));

      await _completarFormulario(
        tester,
        dia: 'Martes',
        especialidad: 'Pediatría',
        medico: 'María Ortega',
        capacidad: 8,
      );
      await _pulsarAlta(tester);

      // Banner con el mensaje EXACTO del backend (RNF-09, nada de JSON).
      expect(
        find.text('El consultorio 2 ya tiene un turno el Martes de 09:00 a 12:00.'),
        findsOneWidget,
      );
      expect(find.text('Turno registrado'), findsNothing);
      expect(repo.llamadasCrear, 1);

      // El formulario conserva la selección para corregir y reintentar.
      expect(find.text('Martes'), findsOneWidget);
      expect(find.text('8'), findsOneWidget);
    });

    testWidgets('el 400 muestra el mensaje del backend y conserva lo escrito',
        (tester) async {
      final repo = _TurnoRepoDePrueba(
        errorCrear: const ErrorDatosInvalidos('La hora de fin debe ser posterior a la de inicio.'),
      );
      await _pumpVista(tester, repo);
      final modelo = _modeloDe(tester);
      modelo.seleccionarHoraInicio(const TimeOfDay(hour: 9, minute: 0));
      modelo.seleccionarHoraFin(const TimeOfDay(hour: 12, minute: 0));

      await _completarFormulario(
        tester,
        dia: 'Martes',
        especialidad: 'Pediatría',
        medico: 'María Ortega',
        capacidad: 8,
      );
      await _pulsarAlta(tester);

      expect(find.text('La hora de fin debe ser posterior a la de inicio.'), findsOneWidget);
    });
  });

  group('Alta de turno · carga del formulario', () {
    testWidgets('sin datos el catálogo no carga: aviso del backend y botón Reintentar',
        (tester) async {
      final repo = _TurnoRepoDePrueba(
        errorDatos: const ErrorConexion('No hay conexión con el servidor.'),
      );
      await _pumpVista(tester, repo);

      expect(repo.llamadasDatos, 1);
      expect(
        find.text('No hay conexión con el servidor.'),
        findsOneWidget,
      );
      expect(find.byType(AltaTurnoView), findsOneWidget);
      // El formulario se sustituye por el Reintentar (no hay catálogos).
      expect(find.text('Datos del turno'), findsNothing);
      expect(find.widgetWithText(OutlinedButton, 'Reintentar'), findsOneWidget);
    });

    testWidgets('el formulario renderiza los catálogos cargados y los horarios',
        (tester) async {
      final repo = _TurnoRepoDePrueba();
      await _pumpVista(tester, repo);

      expect(find.text('Datos del turno'), findsOneWidget);
      final dia = _selector<DiaSemana>(tester, 'Día de la semana');
      final diaTexto = dia.items.map((item) => item.texto).toList();
      // Las etiquetas de presentación van en español con acentos.
      expect(diaTexto, [
        'Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo',
      ]);
      final consultorio = _selector<int>(tester, 'Consultorio');
      expect(consultorio.items.single.texto, 'Planta baja');
      // Placeholder «Ej.: 12» del mock visible en el campo vacío.
      expect(find.text('Ej.: 12'), findsOneWidget);
    });
  });

  group('Alta de turno · barra del rol', () {
    testWidgets('la barra marca «Alta de turno» como sección activa', (tester) async {
      final repo = _TurnoRepoDePrueba();
      await _pumpVista(tester, repo);

      final textoOpcion = find.descendant(
        of: find.byType(NavbarFuncionario),
        matching: find.text('Alta de turno'),
      );
      final seleccion = tester.widget<Semantics>(
        find.ancestor(of: textoOpcion, matching: find.byType(Semantics)).first,
      );
      expect(seleccion.properties.selected, isTrue);
    });
  });
}
