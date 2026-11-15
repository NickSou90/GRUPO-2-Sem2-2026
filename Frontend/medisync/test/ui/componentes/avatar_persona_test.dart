import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/domain/models/agenda.dart';
import 'package:medisync/domain/models/turno.dart' as t;
import 'package:medisync/ui/componentes/avatar_usuario.dart';
import 'package:medisync/ui/componentes/campo_selector.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/funcionario/suspender_turno/componentes/tarjeta_turno.dart';
import 'package:medisync/ui/medico/componentes/contexto_consulta.dart';
import 'package:medisync/ui/paciente/reservar_orden/componentes/tarjeta_medico.dart';

const _url = 'https://storage.test/perfiles/a.png?token=1';

Future<void> _montar(
  WidgetTester tester,
  Widget hijo, {
  double ancho = 1280,
}) async {
  await tester.binding.setSurfaceSize(Size(ancho, 800));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.claro,
      home: Scaffold(body: SingleChildScrollView(child: hijo)),
    ),
  );
  await tester.pumpAndSettle();
}

const _turno = t.Turno(
  id: 51,
  diaSemana: t.DiaSemana.LUNES,
  horaInicio: '09:00:00',
  horaFin: '12:00:00',
  medicoId: 7,
  especialidadId: 3,
  consultorioId: 2,
  capacidadMaxima: 6,
  estado: t.EstadoTurno.HABILITADO,
);

void main() {
  group('AvatarPersona', () {
    testWidgets('con URL muestra la imagen', (tester) async {
      await _montar(
        tester,
        const AvatarPersona(url: _url, nombre: 'Marta Suárez'),
      );
      expect(find.byKey(const Key('imagen-avatar-persona')), findsOneWidget);
    });

    testWidgets('sin URL muestra las iniciales; sin nombre, un ícono', (
      tester,
    ) async {
      await _montar(
        tester,
        const Column(
          children: [
            AvatarPersona(url: null, nombre: 'Marta Suárez'),
            AvatarPersona(url: null, nombre: ''),
          ],
        ),
      );
      expect(find.text('MS'), findsOneWidget);
      expect(find.byIcon(Icons.person_outline), findsOneWidget);
    });
  });

  group('Tarjetas con la foto de la persona', () {
    testWidgets('médico al reservar (web)', (tester) async {
      await _montar(
        tester,
        const TarjetaMedico(
          nombre: 'Marta Suárez',
          urlFoto: _url,
          proximoTexto: null,
          consultoriosTexto: 'Consultorio 3',
          totalHorariosTexto: '0 horarios libres',
          seleccionada: false,
        ),
      );
      expect(find.byKey(const Key('imagen-avatar-persona')), findsOneWidget);
    });

    testWidgets('médico en la tarjeta de turno del funcionario', (
      tester,
    ) async {
      await _montar(
        tester,
        const TarjetaTurno(
          turno: _turno,
          nombreMedico: 'Marta Suárez',
          urlFotoMedico: _url,
          textoEspecialidad: 'Cardiología',
          textoConsultorio: 'Consultorio 3',
        ),
        ancho: 320,
      );
      expect(
        find.byKey(const ValueKey('avatar-medico-turno-51')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('imagen-avatar-persona')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('paciente en el contexto de la consulta del médico', (
      tester,
    ) async {
      await _montar(
        tester,
        ContextoConsulta(
          reserva: ReservaOrden(
            id: 73,
            turnoId: 51,
            fecha: DateTime(2026, 11, 16),
            numero: 1,
            paciente: 'Ana Pérez',
            urlFotoPaciente: null,
          ),
        ),
      );
      expect(find.byKey(const Key('avatar-paciente-consulta')), findsOneWidget);
      expect(find.text('AP'), findsOneWidget);
    });

    testWidgets('selector de médico con foto en cada opción', (tester) async {
      await _montar(
        tester,
        CampoSelector<int>(
          etiqueta: 'Médico',
          items: const [
            OpcionSelector(
              7,
              'Marta Suárez',
              icono: AvatarPersona(url: null, nombre: 'Marta Suárez'),
            ),
          ],
          onChanged: (_) {},
        ),
        ancho: 320,
      );
      await tester.tap(find.byType(DropdownButtonFormField<int>));
      await tester.pumpAndSettle();
      expect(find.text('MS'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });
}
