import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/consulta_repo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/antecedentes_paciente.dart';
import 'package:medisync/domain/models/consulta.dart';
import 'package:medisync/domain/models/pase_consulta.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/medico/registrar_consulta_medica/registrar_consulta_medica_view.dart';

// ---------------------------------------------------------------------------
// Fake repositorio configurable para los tests
// ---------------------------------------------------------------------------

class _FakeConsultaRepo implements ConsultaRepository {
  _FakeConsultaRepo({this.errorAlRegistrar});

  final ApiError? errorAlRegistrar;
  final List<Map<String, Object?>> llamadas = [];

  @override
  Future<Consulta> registrarConsulta({
    required String cedulaPaciente,
    required int idReserva,
    required String motivoConsulta,
    required String diagnostico,
    required String tratamientoIndicado,
    required String instruccionesSeguimiento,
    String? otrosDatos,
    List<PaseSolicitado> pases = const [],
    CambiosAntecedentes? enfermedades,
    CambiosAntecedentes? alergias,
  }) async {
    llamadas.add({
      'pases': pases,
      'cedulaPaciente': cedulaPaciente,
      'idReserva': idReserva,
      'motivoConsulta': motivoConsulta,
      'diagnostico': diagnostico,
      'tratamientoIndicado': tratamientoIndicado,
      'instruccionesSeguimiento': instruccionesSeguimiento,
      'otrosDatos': otrosDatos,
    });
    if (errorAlRegistrar != null) throw errorAlRegistrar!;
    return Consulta(
      id: 42,
      pacienteId: 1,
      medicoId: 2,
      especialidadId: 3,
      fecha: '2026-10-31',
      motivoConsulta: motivoConsulta,
      diagnostico: diagnostico,
      tratamientoIndicado: tratamientoIndicado,
      instruccionesSeguimiento: instruccionesSeguimiento,
      otrosDatos: otrosDatos,
    );
  }
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

Widget _buildApp({required ConsultaRepository repo}) => MaterialApp(
  theme: AppTheme.claro,
  home: Scaffold(body: RegistrarConsultaMedicaView(repositorio: repo)),
);

/// Completa todos los campos obligatorios del formulario.
Future<void> _llenarCamposObligatorios(
  WidgetTester tester, {
  String cedula = '12345678',
}) async {
  await tester.enterText(
    find.widgetWithText(
      TextFormField,
      'Si la cédula es 1.234.567-8, ingresa: 12345678',
    ),
    cedula,
  );
  await tester.enterText(find.widgetWithText(TextFormField, 'Ej. 28'), '28');
  await tester.enterText(
    find.widgetWithText(
      TextFormField,
      'Describa el motivo expresado por el paciente o causa de la atención...',
    ),
    'Dolor de cabeza intenso',
  );
  await tester.enterText(
    find.widgetWithText(
      TextFormField,
      'Diagnóstico clínico, hallazgos médicos o impresión diagnóstica...',
    ),
    'Cefalea tensional',
  );
  await tester.enterText(
    find.widgetWithText(
      TextFormField,
      'Medicamentos, dosis, pautas terapéuticas o procedimientos a seguir...',
    ),
    'Paracetamol 500mg cada 8 horas',
  );
  await tester.enterText(
    find.widgetWithText(
      TextFormField,
      'Pautas de alarma, cuidados complementarios, fecha prevista de próximo control...',
    ),
    'Control en 2 semanas',
  );
}

/// Localiza y pulsa el botón de confirmar.
Future<void> _pulsarConfirmar(WidgetTester tester) async {
  final boton = find.text('Confirmar y registrar consulta');
  await tester.ensureVisible(boton);
  await tester.tap(boton);
  await tester.pumpAndSettle();
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  testWidgets('Valida campos obligatorios vacíos', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repo = _FakeConsultaRepo();
    await tester.pumpWidget(_buildApp(repo: repo));
    await tester.pumpAndSettle();

    await _pulsarConfirmar(tester);

    // Debe mostrar todos los mensajes de validación
    expect(find.text('Ingrese la cédula del paciente'), findsOneWidget);
    expect(find.text('Ingrese el identificador de la reserva'), findsOneWidget);
    expect(find.text('Ingrese el motivo de la consulta'), findsOneWidget);
    expect(find.text('Ingrese el diagnóstico'), findsOneWidget);
    expect(find.text('Ingrese el tratamiento indicado'), findsOneWidget);
    expect(
      find.text('Ingrese las instrucciones de seguimiento'),
      findsOneWidget,
    );

    // No se debió llamar al repositorio
    expect(repo.llamadas, isEmpty);
  });

  testWidgets('Valida cédula con formato inválido', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repo = _FakeConsultaRepo();
    await tester.pumpWidget(_buildApp(repo: repo));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(
        TextFormField,
        'Si la cédula es 1.234.567-8, ingresa: 12345678',
      ),
      '123', // muy corta
    );
    await _pulsarConfirmar(tester);

    expect(
      find.text('La cédula debe contener 7 u 8 dígitos numéricos'),
      findsOneWidget,
    );
    expect(repo.llamadas, isEmpty);
  });

  testWidgets('Rechaza letras en la cédula', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repo = _FakeConsultaRepo();
    await tester.pumpWidget(_buildApp(repo: repo));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(
        TextFormField,
        'Si la cédula es 1.234.567-8, ingresa: 12345678',
      ),
      '12abc45678',
    );
    await _pulsarConfirmar(tester);

    expect(
      find.text('Ingrese la cédula usando solo números, puntos o guion'),
      findsOneWidget,
    );
    expect(repo.llamadas, isEmpty);
  });

  testWidgets('Valida ID de reserva inválido (no numérico)', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repo = _FakeConsultaRepo();
    await tester.pumpWidget(_buildApp(repo: repo));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, 'Ej. 28'), 'abc');
    await _pulsarConfirmar(tester);

    expect(
      find.text('Ingrese un identificador de reserva válido'),
      findsOneWidget,
    );
    expect(repo.llamadas, isEmpty);
  });

  testWidgets('Registra consulta con éxito y limpia formulario', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repo = _FakeConsultaRepo();
    await tester.pumpWidget(_buildApp(repo: repo));
    await tester.pumpAndSettle();

    await _llenarCamposObligatorios(tester, cedula: '1.234.567-8');
    await _pulsarConfirmar(tester);

    // El repositorio recibió exactamente una llamada
    expect(repo.llamadas.length, 1);
    expect(repo.llamadas.first['cedulaPaciente'], '12345678');
    expect(repo.llamadas.first['idReserva'], 28);
    expect(repo.llamadas.first['motivoConsulta'], 'Dolor de cabeza intenso');
    expect(repo.llamadas.first['otrosDatos'], isNull);
    // Sin reserva elegida no hay sección de pases: viaja sin pases.
    expect(repo.llamadas.first['pases'], isEmpty);
    expect(find.byKey(const Key('agregar-pase')), findsNothing);

    // Banner de éxito visible
    expect(
      find.text('Consulta médica #42 registrada con éxito.'),
      findsWidgets,
    );

    // Formulario limpio (los campos de texto deben estar vacíos)
    expect(
      find.widgetWithText(TextFormField, 'Dolor de cabeza intenso'),
      findsNothing,
    );
  });

  testWidgets('Registra consulta con campo "Otros datos" completado', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repo = _FakeConsultaRepo();
    await tester.pumpWidget(_buildApp(repo: repo));
    await tester.pumpAndSettle();

    await _llenarCamposObligatorios(tester);
    await tester.enterText(
      find.widgetWithText(
        TextFormField,
        'Observaciones complementarias, antecedentes relevantes...',
      ),
      'Antecedentes de hipertensión',
    );
    await _pulsarConfirmar(tester);

    expect(repo.llamadas.length, 1);
    expect(repo.llamadas.first['otrosDatos'], 'Antecedentes de hipertensión');
    expect(
      find.text('Consulta médica #42 registrada con éxito.'),
      findsWidgets,
    );
  });

  testWidgets(
    'Maneja error 404 (paciente inexistente) sin limpiar formulario',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      const mensajeError = 'No se encontró un paciente con cédula 12345678';
      final repo = _FakeConsultaRepo(
        errorAlRegistrar: const ErrorNoEncontrado(mensajeError),
      );
      await tester.pumpWidget(_buildApp(repo: repo));
      await tester.pumpAndSettle();

      await _llenarCamposObligatorios(tester);
      await _pulsarConfirmar(tester);

      // Banner de error visible
      expect(find.text(mensajeError), findsWidgets);

      // El formulario NO se limpió: el valor ingresado sigue visible
      expect(find.widgetWithText(TextFormField, '12345678'), findsWidgets);
    },
  );

  testWidgets(
    'Maneja error 409 (reserva no permitida) sin limpiar formulario',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      const mensajeError = 'La reserva 28 no corresponde a este médico';
      final repo = _FakeConsultaRepo(
        errorAlRegistrar: const ErrorConflicto(mensajeError),
      );
      await tester.pumpWidget(_buildApp(repo: repo));
      await tester.pumpAndSettle();

      await _llenarCamposObligatorios(tester);
      await _pulsarConfirmar(tester);

      expect(find.text(mensajeError), findsWidgets);
      // El ID de reserva sigue en pantalla
      expect(find.widgetWithText(TextFormField, '28'), findsWidgets);
    },
  );

  testWidgets(
    'Maneja error 409 (consulta ya realizada) sin limpiar formulario',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      const mensajeError =
          'Ya existe una consulta registrada para la reserva 28';
      final repo = _FakeConsultaRepo(
        errorAlRegistrar: const ErrorConflicto(mensajeError),
      );
      await tester.pumpWidget(_buildApp(repo: repo));
      await tester.pumpAndSettle();

      await _llenarCamposObligatorios(tester);
      await _pulsarConfirmar(tester);

      expect(find.text(mensajeError), findsWidgets);
    },
  );

  testWidgets('El botón Limpiar borra todos los campos y el banner', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    // Configurar con error para que aparezca el banner de error
    final repo = _FakeConsultaRepo(
      errorAlRegistrar: const ErrorConflicto('Error de prueba'),
    );
    await tester.pumpWidget(_buildApp(repo: repo));
    await tester.pumpAndSettle();

    await _llenarCamposObligatorios(tester);
    await _pulsarConfirmar(tester);

    // Verificar que el error está visible
    expect(find.text('Error de prueba'), findsWidgets);

    // Pulsar Limpiar
    final botonLimpiar = find.text('Limpiar');
    await tester.ensureVisible(botonLimpiar);
    await tester.tap(botonLimpiar);
    await tester.pumpAndSettle();

    // Banner y campos deben estar limpios
    expect(find.text('Error de prueba'), findsNothing);
    expect(
      find.widgetWithText(TextFormField, 'Dolor de cabeza intenso'),
      findsNothing,
    );
  });

  testWidgets('Sin desbordamientos en 320px y 1280px', (tester) async {
    for (final ancho in [320.0, 1280.0]) {
      await tester.binding.setSurfaceSize(Size(ancho, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            body: RegistrarConsultaMedicaView(repositorio: _FakeConsultaRepo()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester.takeException(),
        isNull,
        reason: 'No debe haber excepciones en ancho $ancho px',
      );
    }
  });
}
