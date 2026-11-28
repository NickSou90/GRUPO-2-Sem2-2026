import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/app.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/routing/rutas_roles.dart';
import 'package:medisync/ui/compartidas/componentes/navbar_publica.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/estilos/tema_inicio.dart';
import 'package:medisync/ui/paciente/componentes/navbar_paciente.dart';
import 'package:medisync/ui/paciente/movil/shell_paciente_movil.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('guarda el tema oscuro y lo limita al inicio', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final controlador = TemaInicioController();
    await controlador.cargar();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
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
      'light',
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

  testWidgets('el inicio público oscurece solo su propia pantalla', (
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
    expect(Theme.of(tester.element(selector)).brightness, Brightness.dark);

    await tester.tap(find.text('Novedades').first);
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(NavbarPublica))).brightness,
      Brightness.light,
    );
  });

  testWidgets('el tema de paciente solo se aplica en el shell de inicio', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final controlador = TemaInicioController();
    await controlador.cargar();

    Widget armarShell({required bool movil, required bool inicio}) {
      final seccion = inicio
          ? SeccionPaciente.inicio
          : SeccionPaciente.reservasVigentes;
      return MaterialApp(
        theme: AppTheme.claro,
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
                  const SelectorTemaInicio(),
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

      await tester.tap(find.byKey(const ValueKey('selector-tema-inicio')));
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
        'light',
      );
      await tester.tap(find.byKey(const ValueKey('selector-tema-inicio')));
      await tester.pumpAndSettle();
    }

    controlador.dispose();
  });
}
