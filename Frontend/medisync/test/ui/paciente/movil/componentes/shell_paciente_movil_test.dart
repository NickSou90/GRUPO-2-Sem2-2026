import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/data/repositories/notificaciones_repo.dart';
import 'package:medisync/data/services/sesion_actual.dart';
import 'package:medisync/domain/models/notificacion.dart';
import 'package:medisync/domain/models/sesion.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/componentes/panel/campana_notificaciones.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/componentes/navbar_paciente.dart';
import 'package:medisync/ui/paciente/movil/componentes/barra_navegacion_inferior.dart';
import 'package:medisync/ui/paciente/movil/componentes/menu_cuenta_movil.dart';
import 'package:medisync/ui/paciente/movil/shell_paciente_movil.dart';

// Mapeo de prueba: los destinos definitivos los decide el milestone de
// routing (M3/M5); la barra es data-driven (ver BarraNavegacionInferior).
// Plan móvil 10 (ETA 2): la 2ª pestaña es «Reservas» (listado), no
// «Reservar» (el wizard quedó como pantalla apilada del shell).
const _destinos = [
  DestinoTabMovil(
    etiqueta: 'Inicio',
    icono: Icons.home,
    ruta: RutaApp.paciente,
  ),
  DestinoTabMovil(
    etiqueta: 'Reservas',
    icono: Icons.calendar_month,
    ruta: RutaApp.pacienteReservas,
  ),
  DestinoTabMovil(
    etiqueta: 'Historia',
    icono: Icons.assignment,
    ruta: RutaApp.pacienteHistoriaClinica,
  ),
  DestinoTabMovil(
    etiqueta: 'Novedades',
    icono: Icons.campaign,
    ruta: RutaApp.pacienteReservasVigentes,
  ),
];

class _NotificacionesFalsas implements NotificacionesRepo {
  _NotificacionesFalsas(this.lista);

  final List<Notificacion> lista;
  int marcadas = 0;

  @override
  Future<List<Notificacion>> listar() async => lista;

  @override
  Future<int> contarNoLeidas() async =>
      marcadas > 0 ? 0 : lista.where((n) => !n.leida).length;

  @override
  Future<void> marcarLeidas() async => marcadas++;

  @override
  Future<void> eliminar(int id) async {}

  @override
  Future<void> eliminarTodas() async {}
}

ShellPacienteMovil _shell() => ShellPacienteMovil(
  destinosTab: _destinos,
  seccionActual: SeccionPaciente.inicio,
  eyebrow: 'Portal del paciente',
  saludo: 'Hola, Romina',
  child: const Text('Contenido de la ruta'),
);

void main() {
  for (final ancho in [320.0, 430.0, 500.0]) {
    testWidgets(
      'ShellPacienteMovil arma cabecera, contenido y barra en $ancho',
      (tester) async {
        await tester.binding.setSurfaceSize(Size(ancho, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          MaterialApp(theme: AppTheme.claro, home: _shell()),
        );

        // Cabecera (marca + slots) y contenido de la ruta.
        expect(find.byKey(const ValueKey('medisync-logo')), findsOneWidget);
        expect(find.text('MediSync'), findsOneWidget);
        expect(find.text('PORTAL DEL PACIENTE'), findsOneWidget);
        expect(find.text('Hola, Romina'), findsOneWidget);
        expect(find.text('Contenido de la ruta'), findsOneWidget);

        // Barra inferior con las 4 pestañas.
        expect(find.text('Inicio'), findsOneWidget);
        expect(find.text('Reservas'), findsOneWidget);
        expect(find.text('Historia'), findsOneWidget);
        expect(find.text('Novedades'), findsOneWidget);
        expect(find.byIcon(Icons.campaign), findsOneWidget);

        // El frame respeta su scroll ancho máximo y evita overflows.
        expect(tester.takeException(), isNull);
        final frame = tester.getSize(find.byType(Scaffold));
        expect(frame.width, lessThanOrEqualTo(AppTheme.anchoFrameMovil));
      },
    );
  }

  testWidgets('El Scaffold del shell respeta el teclado y la SafeArea', (
    tester,
  ) async {
    await tester.pumpWidget(MaterialApp(theme: AppTheme.claro, home: _shell()));

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.resizeToAvoidBottomInset, isTrue);
    expect(find.byType(SafeArea), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('La pestaña activa sigue a seccionActual', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: ShellPacienteMovil(
          destinosTab: _destinos,
          seccionActual: SeccionPaciente.inicio,
          destinoActual: RutaApp.pacienteReservas,
          child: const Text('Contenido de la ruta'),
        ),
      ),
    );

    final estiloActivar = tester.widget<Text>(find.text('Reservas')).style!;
    expect(estiloActivar.color, AppTheme.primario);
    expect(estiloActivar.fontWeight, FontWeight.w700);

    final estiloInactivar = tester.widget<Text>(find.text('Inicio')).style!;
    expect(estiloInactivar.color, AppTheme.textoSecundario);
    expect(tester.takeException(), isNull);
  });

  testWidgets('destinoActual prevalece para marcar la pestaña', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: ShellPacienteMovil(
          destinosTab: _destinos,
          seccionActual: SeccionPaciente.inicio,
          destinoActual: RutaApp.pacienteHistoriaClinica,
          child: const Text('Contenido de la ruta'),
        ),
      ),
    );

    final estiloActivar = tester.widget<Text>(find.text('Historia')).style!;
    expect(estiloActivar.color, AppTheme.primario);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'floatingActionButton (plan móvil 10, ETA 3): el slot del Scaffold '
    'posiciona el FAB que llega armado',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: ShellPacienteMovil(
            destinosTab: _destinos,
            seccionActual: SeccionPaciente.inicio,
            destinoActual: RutaApp.pacienteReservas,
            // El FAB lo arma `seleccionarShellPaciente`; el shell solo lo
            // posiciona. Marcador propio para probar el slot en aislado.
            floatingActionButton: FloatingActionButton.extended(
              key: const Key('reservas-fab-crear'),
              onPressed: () {},
              icon: const Icon(Icons.add),
              label: const Text('Crear nueva reserva'),
            ),
            child: const Text('Contenido de la ruta'),
          ),
        ),
      );

      // El FAB cae en el slot del Scaffold y queda visible en el árbol.
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.floatingActionButton, isNotNull);
      expect(find.byKey(const Key('reservas-fab-crear')), findsOneWidget);
      expect(find.text('Crear nueva reserva'), findsOneWidget);
      expect(find.byIcon(Icons.add), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final ancho in [320.0, 430.0]) {
    testWidgets(
      'Con sesión, la cabecera tiene la campana (con bolita de no leídas) y '
      'el avatar; el panel abre sin desbordar en $ancho',
      (tester) async {
        await tester.binding.setSurfaceSize(Size(ancho, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final sesion = SesionActual()
          ..guardar(
            const Sesion(
              tokenAcceso: 'token-de-prueba',
              tokenRefresco: null,
              usuarioId: 'usuario-1',
              correo: 'paciente@medisync.test',
              nombreCompleto: 'Ana Pérez',
              perfil: Perfil.PACIENTE,
            ),
          );
        addTearDown(sesion.dispose);
        final notificaciones = _NotificacionesFalsas([
          Notificacion(
            id: 1,
            titulo: 'Turno suspendido',
            mensaje: 'Su consulta del lunes fue suspendida.',
            fecha: DateTime(2026, 11, 10, 9, 30),
            leida: false,
          ),
        ]);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.claro,
            home: ShellPacienteMovil(
              destinosTab: _destinos,
              sesion: sesion,
              repositorioNotificaciones: notificaciones,
              child: const Text('Contenido de la ruta'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(CampanaNotificaciones.clave), findsOneWidget);
        expect(find.byKey(MenuCuentaMovil.claveBoton), findsOneWidget);
        expect(
          find.byKey(CampanaNotificaciones.claveIndicadorNoLeidas),
          findsOneWidget,
        );

        await tester.tap(find.byKey(CampanaNotificaciones.clave));
        await tester.pumpAndSettle();
        expect(find.text('Turno suspendido'), findsOneWidget);
        expect(notificaciones.marcadas, 1);
        expect(
          find.byKey(CampanaNotificaciones.claveIndicadorNoLeidas),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'floatingActionButton ausente (null): sin FAB (Inicio/Perfil/etc. y web)',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.claro, home: _shell()),
      );

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.floatingActionButton, isNull);
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
