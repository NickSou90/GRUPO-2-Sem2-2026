import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/app.dart';
import 'package:medisync/l10n/idioma_app.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/compartidas/componentes/navbar_publica.dart';
import 'package:medisync/ui/compartidas/componentes/selector_idioma_inicio.dart';
import 'package:medisync/ui/compartidas/cuenta/preferencias_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('resolverIdioma', () {
    const disponibles = AppLocalizations.supportedLocales;

    test('usa el idioma del dispositivo si está traducido', () {
      expect(
        resolverIdioma(const [Locale('en', 'US')], disponibles),
        const Locale('en'),
      );
      expect(
        resolverIdioma(const [Locale('es', 'UY')], disponibles),
        const Locale('es'),
      );
    });

    test('toma el primero traducido de la lista del dispositivo', () {
      expect(
        resolverIdioma(
          const [Locale('fr', 'FR'), Locale('en', 'GB')],
          disponibles,
        ),
        const Locale('en'),
      );
    });

    test('sin ninguno traducido, español', () {
      expect(
        resolverIdioma(const [Locale('pt', 'BR')], disponibles),
        idiomaPorDefecto,
      );
      expect(resolverIdioma(null, disponibles), idiomaPorDefecto);
    });
  });

  group('IdiomaController', () {
    test('sin preferencia guardada queda en automático', () async {
      SharedPreferences.setMockInitialValues({});
      final idioma = IdiomaController();
      addTearDown(idioma.dispose);
      await idioma.cargar();
      expect(idioma.preferencia, PreferenciaIdioma.automatico);
      expect(idioma.locale, isNull);
    });

    test('guarda el idioma elegido y lo recupera', () async {
      SharedPreferences.setMockInitialValues({});
      final idioma = IdiomaController();
      addTearDown(idioma.dispose);
      await idioma.cambiar(PreferenciaIdioma.ingles);
      expect(idioma.locale, const Locale('en'));

      final otro = IdiomaController();
      addTearDown(otro.dispose);
      await otro.cargar();
      expect(otro.preferencia, PreferenciaIdioma.ingles);
    });

    test('volver a automático borra la preferencia guardada', () async {
      SharedPreferences.setMockInitialValues({
        IdiomaController.clavePreferencia: 'en',
      });
      final idioma = IdiomaController();
      addTearDown(idioma.dispose);
      await idioma.cambiar(PreferenciaIdioma.automatico);
      final guardadas = await SharedPreferences.getInstance();
      expect(guardadas.containsKey(IdiomaController.clavePreferencia), isFalse);
    });
  });

  testWidgets('sin traducciones cargadas, los textos salen en español', (
    tester,
  ) async {
    late AppLocalizations textos;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            textos = context.textos;
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(textos.preferenciasTitulo, 'Preferencias');
  });

  group('en la app', () {
    Future<void> montar(WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(MediSyncApp(ubicacionInicial: RutaApp.inicio.path));
      await tester.pumpAndSettle();
    }

    String idiomaActivo(WidgetTester tester) => Localizations.localeOf(
      tester.element(find.byType(Scaffold).first),
    ).languageCode;

    testWidgets('con un dispositivo en inglés arranca en inglés', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
      await montar(tester);
      expect(idiomaActivo(tester), 'en');
    });

    testWidgets('con un dispositivo en otro idioma arranca en español', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.platformDispatcher.localesTestValue = const [Locale('fr', 'FR')];
      await montar(tester);
      expect(idiomaActivo(tester), 'es');
    });

    testWidgets('la portada pública se muestra traducida', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
      await montar(tester);
      expect(find.text('Smart, connected healthcare management'), findsOneWidget);
      expect(find.text('Contact'), findsWidgets);
      expect(find.text('Gestión médica inteligente y conectada'), findsNothing);
      expect(find.text('Contacto'), findsNothing);
    });

    testWidgets('la elección guardada manda sobre el dispositivo', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        IdiomaController.clavePreferencia: 'en',
      });
      await montar(tester);
      expect(idiomaActivo(tester), 'en');
    });
  });

  testWidgets('elegir English en Preferencias cambia los textos al instante', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final idioma = IdiomaController();
    addTearDown(idioma.dispose);
    await tester.runAsync(idioma.cargar);
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ListenableBuilder(
        listenable: idioma,
        builder: (context, _) => MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: idioma.locale,
          localeListResolutionCallback: resolverIdioma,
          home: IdiomaScope(
            controller: idioma,
            child: const Scaffold(body: PreferenciasView()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Apariencia'), findsOneWidget);

    await tester.tap(find.byKey(PreferenciasView.claveIdioma));
    await tester.pumpAndSettle();
    // El desplegable avisa el cambio al terminar de cerrarse el menú.
    await tester.tap(find.text('English').last);
    await tester.pumpAndSettle();
    // Deja terminar el guardado en las preferencias locales.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();

    expect(idioma.preferencia, PreferenciaIdioma.ingles);
    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('Apariencia'), findsNothing);
  });

  testWidgets('el botón de idioma de la barra pública cambia a English', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(MediSyncApp(ubicacionInicial: RutaApp.inicio.path));
    await tester.pumpAndSettle();
    expect(find.text('Contacto'), findsOneWidget);

    await tester.tap(find.byKey(SelectorIdiomaInicio.clave));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Contact'), findsOneWidget);
    expect(find.text('Contacto'), findsNothing);
    final preferencias = await SharedPreferences.getInstance();
    expect(preferencias.getString(IdiomaController.clavePreferencia), 'en');
  });

  testWidgets('en pantalla angosta el idioma está en el menú hamburguesa', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(MediSyncApp(ubicacionInicial: RutaApp.inicio.path));
    await tester.pumpAndSettle();
    expect(find.byKey(SelectorIdiomaInicio.clave), findsNothing);

    await tester.tap(find.byKey(NavbarPublica.claveMenuCompacto));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Contact'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
