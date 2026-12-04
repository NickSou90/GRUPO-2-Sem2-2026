import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:medisync/data/repositories/contacto_repo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/compartidas/contacto/contacto_view.dart';
import 'package:medisync/ui/compartidas/contacto/textos_contacto.dart';
import 'package:medisync/ui/compartidas/inicio/inicio_view.dart';
import 'package:medisync/ui/compartidas/novedades/novedades_publicas_view.dart';
import 'package:medisync/ui/estilos/app_theme.dart';

class _ContactoRepoFalso implements ContactoRepo {
  final enviados = <(String, String, String)>[];

  @override
  Future<void> enviar({
    required String nombre,
    required String correo,
    required String mensaje,
  }) async => enviados.add((nombre, correo, mensaje));
}

void main() {
  Future<void> abrir(
    WidgetTester tester, {
    EnviarContacto? onEnviar,
    double ancho = 1280,
  }) async {
    await tester.binding.setSurfaceSize(Size(ancho, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: ContactoView(onEnviar: onEnviar),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> enviar(WidgetTester tester) async {
    final boton = find.byKey(const ValueKey('contacto-enviar'));
    await tester.ensureVisible(boton);
    await tester.tap(boton);
    await tester.pumpAndSettle();
  }

  for (final ancho in [320.0, 420.0, 800.0, 1280.0, 2560.0]) {
    testWidgets('Contacto se muestra sin desbordes en $ancho', (tester) async {
      await abrir(tester, ancho: ancho);

      expect(find.text(TextosContacto.titulo), findsOneWidget);
      for (final (_, rotulo, valor) in TextosContacto.datos) {
        expect(find.text(rotulo), findsOneWidget);
        expect(find.text(valor), findsOneWidget);
      }
      expect(find.byKey(const ValueKey('contacto-nombre')), findsOneWidget);
      expect(find.byKey(const ValueKey('contacto-correo')), findsOneWidget);
      expect(find.byKey(const ValueKey('contacto-mensaje')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Contacto adapta textos e iconos al tema oscuro', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.temaInicio(oscuro: true, publico: true),
        home: const ContactoView(),
      ),
    );
    await tester.pumpAndSettle();

    final titulo = tester.widget<Text>(find.text(TextosContacto.titulo));
    final (icono, rotulo, _) = TextosContacto.datos.first;
    final textoRotulo = tester.widget<Text>(find.text(rotulo));
    final textoValor = tester
        .widgetList<SelectableText>(find.byType(SelectableText))
        .first;
    final iconoContacto = tester.widget<Icon>(find.byIcon(icono));

    expect(titulo.style!.color, PaletaInicio.oscura.texto);
    expect(textoRotulo.style!.color, PaletaInicio.oscura.texto);
    expect(textoValor.style!.color, PaletaInicio.oscura.textoSecundario);
    expect(iconoContacto.color, PaletaInicio.oscura.acentoPublicoBrillante);
    expect(
      _contraste(titulo.style!.color!, PaletaInicio.oscura.superficie),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contraste(textoValor.style!.color!, PaletaInicio.oscura.superficie),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contraste(iconoContacto.color!, PaletaInicio.oscura.superficie),
      greaterThanOrEqualTo(3),
    );
  });

  testWidgets('Valida los campos obligatorios y el formato del correo', (
    tester,
  ) async {
    var envios = 0;
    await abrir(tester, onEnviar: (_) async => envios++);

    await enviar(tester);
    expect(find.text(TextosContacto.errorNombre), findsOneWidget);
    expect(find.text(TextosContacto.errorCorreoVacio), findsOneWidget);
    expect(find.text(TextosContacto.errorMensaje), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('contacto-correo')),
      'no-es-correo',
    );
    await enviar(tester);
    expect(find.text(TextosContacto.errorCorreoInvalido), findsOneWidget);
    expect(envios, 0);
  });

  testWidgets('Envía el mensaje, confirma y limpia el formulario', (
    tester,
  ) async {
    MensajeContacto? recibido;
    await abrir(tester, onEnviar: (mensaje) async => recibido = mensaje);

    await tester.enterText(
      find.byKey(const ValueKey('contacto-nombre')),
      ' Ana Pérez ',
    );
    await tester.enterText(
      find.byKey(const ValueKey('contacto-correo')),
      'ana@correo.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('contacto-mensaje')),
      'Quiero información',
    );
    await enviar(tester);

    expect(recibido?.nombre, 'Ana Pérez');
    expect(recibido?.correo, 'ana@correo.com');
    expect(recibido?.mensaje, 'Quiero información');
    expect(find.text(TextosContacto.envioExitoso), findsOneWidget);
    expect(find.text('Ana Pérez'), findsNothing);
  });

  testWidgets('Si el envío falla avisa y conserva lo escrito', (tester) async {
    await abrir(tester, onEnviar: (_) async => throw Exception('sin red'));

    await tester.enterText(
      find.byKey(const ValueKey('contacto-nombre')),
      'Ana',
    );
    await tester.enterText(
      find.byKey(const ValueKey('contacto-correo')),
      'ana@correo.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('contacto-mensaje')),
      'Hola',
    );
    await enviar(tester);

    expect(find.text(TextosContacto.envioFallido), findsOneWidget);
    expect(find.text('Ana'), findsOneWidget);
  });

  testWidgets('Si el backend rechaza el mensaje muestra su motivo', (
    tester,
  ) async {
    const motivo =
        'Se enviaron demasiados mensajes. Inténtelo de nuevo más tarde.';
    await abrir(
      tester,
      onEnviar: (_) async => throw const ErrorDatosInvalidos(motivo, 429),
    );

    await tester.enterText(
      find.byKey(const ValueKey('contacto-nombre')),
      'Ana',
    );
    await tester.enterText(
      find.byKey(const ValueKey('contacto-correo')),
      'ana@correo.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('contacto-mensaje')),
      'Hola',
    );
    await enviar(tester);

    expect(find.text(motivo), findsOneWidget);
    expect(find.text(TextosContacto.envioFallido), findsNothing);
    expect(find.text('Ana'), findsOneWidget);
  });

  testWidgets('Desde el router, el formulario envía por el repositorio', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repo = _ContactoRepoFalso();
    final router = crearAppRouter(
      ubicacionInicial: RutaApp.contacto.path,
      repositorioContacto: repo,
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('contacto-nombre')),
      'Ana',
    );
    await tester.enterText(
      find.byKey(const ValueKey('contacto-correo')),
      'ana@correo.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('contacto-mensaje')),
      'Hola',
    );
    await enviar(tester);

    expect(repo.enviados, [('Ana', 'ana@correo.com', 'Hola')]);
    expect(find.text(TextosContacto.envioExitoso), findsOneWidget);
  });

  testWidgets('La píldora «Contacto» del inicio abre la pantalla y '
      '«Inicio» vuelve', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final router = crearAppRouter(ubicacionInicial: RutaApp.inicio.path);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Contacto'));
    await tester.pumpAndSettle();
    expect(find.byType(ContactoView), findsOneWidget);
    expect(
      router.routerDelegate.currentConfiguration.uri.path,
      RutaApp.contacto.path,
    );

    // «Novedades» abre la página pública de novedades.
    await tester.tap(find.text('Novedades'));
    await tester.pumpAndSettle();
    expect(find.byType(NovedadesPublicasView), findsOneWidget);
    expect(
      router.routerDelegate.currentConfiguration.uri.path,
      RutaApp.novedades.path,
    );

    GoRouter.of(tester.element(find.byType(NovedadesPublicasView)))
        .goNamed(RutaApp.contacto.name);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Inicio'));
    await tester.pumpAndSettle();
    expect(find.byType(InicioView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

double _contraste(Color primero, Color segundo) {
  final luminanciaAlta = primero.computeLuminance() > segundo.computeLuminance()
      ? primero.computeLuminance()
      : segundo.computeLuminance();
  final luminanciaBaja = primero.computeLuminance() < segundo.computeLuminance()
      ? primero.computeLuminance()
      : segundo.computeLuminance();
  return (luminanciaAlta + 0.05) / (luminanciaBaja + 0.05);
}
