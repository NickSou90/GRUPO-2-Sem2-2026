import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/app.dart';
import 'package:medisync/data/repositories/pase_repo.dart';
import 'package:medisync/data/repositories/reserva_repo_mock.dart';
import 'package:medisync/domain/models/pase_paciente.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/routing/rutas_roles.dart';
import 'package:medisync/ui/compartidas/componentes/navbar_publica.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/estilos/tema_inicio.dart';
import 'package:medisync/ui/paciente/movil/componentes/menu_cuenta_movil.dart';
import 'package:medisync/ui/paciente/componentes/navbar_paciente.dart';
import 'package:medisync/ui/paciente/movil/shell_paciente_movil.dart';
import 'package:medisync/ui/paciente/reservar_orden/reservar_orden_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _PasesVacios implements PasesPacienteRepo {
  const _PasesVacios();

  @override
  Future<List<PasePaciente>> listarMisPases() async => const [];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('guarda el tema oscuro y lo aplica en todas las secciones', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final controlador = TemaInicioController();
    await controlador.cargar();

    await tester.pumpWidget(
      AnimatedBuilder(
        animation: controlador,
        builder: (context, _) => MaterialApp(
          theme: AppTheme.claro,
          darkTheme: AppTheme.temaInicio(oscuro: true),
          themeMode: controlador.oscuro ? ThemeMode.dark : ThemeMode.light,
          home: TemaInicioScope(
            controller: controlador,
            child: Scaffold(
              body: Column(
                children: [
                  TemaInicioLocal(
                    child: Builder(
                      builder: (context) => Column(
                        children: [
                          const SelectorTemaInicio(),
                          Text(
                            Theme.of(context).brightness.name,
                            key: const ValueKey('brillo-inicio'),
                          ),
                          Text(
                            AppTheme.paleta(context).superficie.toString(),
                            key: const ValueKey('superficie-inicio'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Builder(
                    builder: (context) => Text(
                      Theme.of(context).brightness.name,
                      key: const ValueKey('brillo-otra-seccion'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('light'), findsNWidgets(2));
    expect(find.text('dark'), findsNothing);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('superficie-inicio'))).data,
      PaletaInicio.clara.superficie.toString(),
    );

    await tester.tap(find.byKey(const ValueKey('selector-tema-inicio')));
    await tester.pumpAndSettle();

    expect(
      tester.widget<Text>(find.byKey(const ValueKey('brillo-inicio'))).data,
      'dark',
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('brillo-otra-seccion')))
          .data,
      'dark',
    );
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('superficie-inicio'))).data,
      PaletaInicio.oscura.superficie.toString(),
    );

    final preferencias = await SharedPreferences.getInstance();
    expect(preferencias.getBool(TemaInicioController.clavePreferencia), isTrue);
    controlador.dispose();
  });

  test('recupera la preferencia al crear otro controlador', () async {
    SharedPreferences.setMockInitialValues({
      TemaInicioController.clavePreferencia: true,
    });
    final controlador = TemaInicioController();

    await controlador.cargar();

    expect(controlador.oscuro, isTrue);
    controlador.dispose();
  });

  testWidgets('el inicio público conserva el tema al navegar', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(MediSyncApp(ubicacionInicial: RutaApp.inicio.path));
    await tester.pumpAndSettle();

    final selector = find.byKey(const ValueKey('selector-tema-inicio'));
    expect(selector, findsOneWidget);
    expect(Theme.of(tester.element(selector)).brightness, Brightness.light);

    await tester.tap(selector);
    await tester.pumpAndSettle();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    expect(Theme.of(tester.element(selector)).brightness, Brightness.dark);

    await tester.tap(find.text('Novedades').first);
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(NavbarPublica))).brightness,
      Brightness.dark,
    );
  });

  testWidgets('cambiar el tema desde reservar orden no duplica Material', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final controlador = TemaInicioController();
    await controlador.cargar();
    addTearDown(controlador.dispose);
    await tester.binding.setSurfaceSize(const Size(1680, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      AnimatedBuilder(
        animation: controlador,
        builder: (context, _) => MaterialApp(
          theme: AppTheme.claro,
          darkTheme: AppTheme.temaInicio(oscuro: true),
          themeMode: controlador.oscuro ? ThemeMode.dark : ThemeMode.light,
          home: TemaInicioScope(
            controller: controlador,
            child: Builder(
              builder: (context) => seleccionarShellPaciente(
                context,
                movil: false,
                seccionActual: SeccionPaciente.reservarOrden,
                destinoActual: RutaApp.pacienteReservarOrden,
                child: ReservarOrdenView(
                  repositorio: ReservaRepoMock(),
                  repositorioPases: const _PasesVacios(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavbarPaciente), findsOneWidget);
    await tester.tap(find.byTooltip('Abrir menú de la cuenta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Modo oscuro'));
    await tester.pumpAndSettle();

    expect(
      Theme.of(tester.element(find.byType(NavbarPaciente))).brightness,
      Brightness.dark,
    );
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Abrir menú de la cuenta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Modo claro'));
    await tester.pumpAndSettle();

    expect(
      Theme.of(tester.element(find.byType(NavbarPaciente))).brightness,
      Brightness.light,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('el tema de paciente se conserva en todas sus secciones', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final controlador = TemaInicioController();
    await controlador.cargar();

    Widget armarShell({required bool movil, required bool inicio}) {
      final seccion = inicio
          ? SeccionPaciente.inicio
          : SeccionPaciente.reservasVigentes;
      return AnimatedBuilder(
        animation: controlador,
        builder: (context, _) => MaterialApp(
          theme: AppTheme.claro,
          darkTheme: AppTheme.temaInicio(oscuro: true),
          themeMode: controlador.oscuro ? ThemeMode.dark : ThemeMode.light,
          home: TemaInicioScope(
            controller: controlador,
            child: Builder(
              builder: (context) => seleccionarShellPaciente(
                context,
                movil: movil,
                seccionActual: seccion,
                destinoActual: seccion.ruta,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Builder(
                      builder: (context) => Text(
                        Theme.of(context).brightness.name,
                        key: const ValueKey('brillo-shell-paciente'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    for (final movil in [false, true]) {
      await tester.pumpWidget(armarShell(movil: movil, inicio: true));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('brillo-shell-paciente')))
            .data,
        'light',
      );
      await controlador.alternar();
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('brillo-shell-paciente')))
            .data,
        'dark',
      );
      if (movil) {
        expect(find.byType(ShellPacienteMovil), findsOneWidget);
      } else {
        expect(find.byType(NavbarPaciente), findsOneWidget);
      }

      await tester.pumpWidget(armarShell(movil: movil, inicio: false));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('brillo-shell-paciente')))
            .data,
        'dark',
      );
      await controlador.alternar();
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('brillo-shell-paciente')))
            .data,
        'light',
      );
    }

    controlador.dispose();
  });

  testWidgets('el menú móvil de cuenta permite cambiar el tema', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final controlador = TemaInicioController();
    await controlador.cargar();
    addTearDown(controlador.dispose);

    await tester.pumpWidget(
      AnimatedBuilder(
        animation: controlador,
        builder: (context, _) => MaterialApp(
          theme: AppTheme.claro,
          darkTheme: AppTheme.temaInicio(oscuro: true),
          themeMode: controlador.oscuro ? ThemeMode.dark : ThemeMode.light,
          home: TemaInicioScope(
            controller: controlador,
            child: const Scaffold(body: MenuCuentaMovil(sesion: null)),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(MenuCuentaMovil.claveBoton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Modo oscuro'));
    await tester.pumpAndSettle();

    expect(controlador.oscuro, isTrue);
    expect(
      Theme.of(tester.element(find.byKey(MenuCuentaMovil.claveBoton))).brightness,
      Brightness.dark,
    );
  });
}
