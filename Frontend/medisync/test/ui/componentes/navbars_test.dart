import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/compartidas/iniciar_sesion/iniciar_sesion_view.dart';
import 'package:medisync/ui/paciente/registrarse/registro_view.dart';
import 'package:medisync/ui/compartidas/inicio/inicio_view.dart';
import 'package:medisync/ui/componentes/boton_degradado.dart';
import 'package:medisync/ui/componentes/panel/barra_panel.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/administrador/componentes_admin/navbar_admin.dart';
import 'package:medisync/ui/medico/componentes/navbar_medico.dart';
import 'package:medisync/ui/funcionario/componentes/navbar_funcionario.dart';
import 'package:medisync/ui/paciente/componentes/navbar_paciente.dart';
import 'package:medisync/ui/compartidas/componentes/navbar_publica.dart';

import '../../support/acciones_cuenta.dart';

void main() {
  for (final ancho in [320.0, 1280.0, 1920.0]) {
    testWidgets('NavbarAdmin selecciona y navega en $ancho', (tester) async {
      await tester.binding.setSurfaceSize(Size(ancho, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      SeccionAdmin? destino;
      var cerroSesion = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            appBar: NavbarAdmin(
              seccionActual: SeccionAdmin.altaConsultorios,
              onSeleccionar: (seccion) => destino = seccion,
              onCerrarSesion: () => cerroSesion = true,
            ),
          ),
        ),
      );
      expect(find.byKey(const ValueKey('medisync-logo')), findsOneWidget);

      if (find.byType(MenuBar).evaluate().isEmpty) {
        expect(ancho, lessThan(1920));
        await tester.tap(find.byTooltip('Abrir navegación'));
        await tester.pumpAndSettle();
        expect(find.text('Estadísticas'), findsOneWidget);
      } else {
        expect(find.byTooltip('Abrir navegación'), findsNothing);
        final logo = tester.getRect(
          find.byKey(const ValueKey('medisync-logo')),
        );
        final inicio = tester.getRect(find.text('Inicio'));
        final cuenta = tester.getRect(find.text('Administrador'));
        expect(logo.left, lessThan(inicio.left));
        expect(inicio.left, lessThan(cuenta.left));
      }
      expect(find.byIcon(Icons.person_outline), findsOneWidget);

      final altas = find.byKey(const ValueKey('admin-nav-altas'));
      expect(tester.widget<Semantics>(altas).properties.selected, isTrue);
      expect(
        find.byKey(const ValueKey('admin-nav-altaConsultorios')),
        findsNothing,
      );
      await tester.tap(altas);
      await tester.pumpAndSettle();
      for (final seccion in [
        SeccionAdmin.altaPacientes,
        SeccionAdmin.altaUsuarios,
        SeccionAdmin.altaEspecialidades,
        SeccionAdmin.altaConsultorios,
      ]) {
        expect(
          find.byKey(ValueKey('admin-nav-${seccion.name}')).hitTestable(),
          findsOneWidget,
        );
      }
      final consultorios = find.byKey(
        const ValueKey('admin-nav-altaConsultorios'),
      );
      expect(
        tester.widget<Semantics>(consultorios).properties.selected,
        isTrue,
      );
      await tester.tap(consultorios);
      await tester.pumpAndSettle();

      expect(destino, SeccionAdmin.altaConsultorios);
      expect(consultorios, findsNothing);
      expect(find.text('Administrador'), findsOneWidget);
      await tocarCerrarSesion(tester);
      expect(cerroSesion, isTrue);
      expect(tester.takeException(), isNull);
    });
  }

  // En los tests la fuente es más ancha: a 1280 la barra ya va compacta.
  for (final ancho in [1600.0, 1920.0]) {
    testWidgets(
      'La navegación del panel queda centrada en la barra en $ancho, aunque '
      'la cuenta sea más ancha que el logo',
      (tester) async {
        await tester.binding.setSurfaceSize(Size(ancho, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.claro,
            home: Scaffold(
              appBar: NavbarMedico(
                nombreUsuario: 'Medico Prueba',
                onSeleccionar: (_) {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final izquierda = tester.getTopLeft(find.text('Inicio')).dx;
        final derecha = tester.getTopRight(find.text('Novedades')).dx;
        expect(
          (izquierda + derecha) / 2,
          moreOrLessEquals(ancho / 2, epsilon: 2),
        );
        // Sin pisar la cuenta.
        expect(
          derecha,
          lessThan(tester.getTopLeft(find.byKey(BarraPanel.claveCuenta)).dx),
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final ancho in [320.0, 1280.0]) {
    testWidgets('NavbarMedico selecciona y navega en $ancho', (tester) async {
      await tester.binding.setSurfaceSize(Size(ancho, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      SeccionMedico? destino;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            appBar: NavbarMedico(
              seccionActual: SeccionMedico.turnos,
              onSeleccionar: (seccion) => destino = seccion,
            ),
          ),
        ),
      );
      expect(find.byKey(const ValueKey('medisync-logo')), findsOneWidget);

      if (find.byTooltip('Abrir navegación').evaluate().isNotEmpty) {
        await tester.tap(find.byTooltip('Abrir navegación'));
        await tester.pumpAndSettle();
        final opciones = tester.widgetList<CheckedPopupMenuItem<int>>(
          find.byType(CheckedPopupMenuItem<int>),
        );
        expect(opciones.map((opcion) => (opcion.child! as Text).data), [
          'Inicio',
          'Mis turnos',
          'Crear consulta',
          'Otorgar pase',
          'Novedades',
        ]);
        expect(opciones.where((opcion) => opcion.checked).single.value, 1);
        await tester.tap(
          find.widgetWithText(CheckedPopupMenuItem<int>, 'Mis turnos'),
        );
      } else {
        expect(
          find.byType(TextButton),
          findsNWidgets(
            SeccionMedico.values.where((s) => s.cuenta == null).length,
          ),
        );
        final seleccion = tester.widget<Semantics>(
          find
              .ancestor(
                of: find.text('Mis turnos'),
                matching: find.byType(Semantics),
              )
              .first,
        );
        expect(seleccion.properties.selected, isTrue);
        final inicio = tester.widget<Semantics>(
          find
              .ancestor(
                of: find.text('Inicio'),
                matching: find.byType(Semantics),
              )
              .first,
        );
        expect(inicio.properties.selected, isFalse);
        await tester.tap(find.text('Mis turnos'));
      }
      await tester.pumpAndSettle();

      expect(destino, SeccionMedico.turnos);
      expect(tester.takeException(), isNull);
    });
  }

  for (final ancho in [320.0, 1280.0]) {
    testWidgets('NavbarFuncionario selecciona y navega en $ancho', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(ancho, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      SeccionFuncionario? destino;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            appBar: NavbarFuncionario(
              seccionActual: SeccionFuncionario.emitirOrden,
              onSeleccionar: (seccion) => destino = seccion,
            ),
          ),
        ),
      );
      expect(find.byKey(const ValueKey('medisync-logo')), findsOneWidget);

      if (find.byTooltip('Abrir navegación').evaluate().isNotEmpty) {
        await tester.tap(find.byTooltip('Abrir navegación'));
        await tester.pumpAndSettle();
        final opciones = tester.widgetList<CheckedPopupMenuItem<int>>(
          find.byType(CheckedPopupMenuItem<int>),
        );
        expect(opciones.map((opcion) => (opcion.child! as Text).data), [
          'Inicio',
          'Alta de turno',
          'Suspender turno',
          'Habilitar turno',
          'Turnos por consultorio',
          'Emitir orden',
          'Novedades',
        ]);
        expect(opciones.where((opcion) => opcion.checked).single.value, 5);
        await tester.tap(
          find.widgetWithText(CheckedPopupMenuItem<int>, 'Emitir orden'),
        );
      } else {
        expect(
          find.byType(TextButton),
          findsNWidgets(
            SeccionFuncionario.values.where((s) => s.cuenta == null).length,
          ),
        );
        final seleccion = tester.widget<Semantics>(
          find
              .ancestor(
                of: find.text('Emitir orden'),
                matching: find.byType(Semantics),
              )
              .first,
        );
        expect(seleccion.properties.selected, isTrue);
        final inicio = tester.widget<Semantics>(
          find
              .ancestor(
                of: find.text('Inicio'),
                matching: find.byType(Semantics),
              )
              .first,
        );
        expect(inicio.properties.selected, isFalse);
        await tester.ensureVisible(find.text('Emitir orden'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Emitir orden'));
      }
      await tester.pumpAndSettle();

      expect(destino, SeccionFuncionario.emitirOrden);
      expect(tester.takeException(), isNull);
    });
  }

  for (final ancho in [320.0, 1280.0]) {
    testWidgets('NavbarPaciente selecciona y navega en $ancho', (tester) async {
      await tester.binding.setSurfaceSize(Size(ancho, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      SeccionPaciente? destino;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            appBar: NavbarPaciente(
              seccionActual: SeccionPaciente.historiaClinica,
              onSeleccionar: (seccion) => destino = seccion,
            ),
          ),
        ),
      );
      expect(find.byKey(const ValueKey('medisync-logo')), findsOneWidget);

      if (find.byTooltip('Abrir navegación').evaluate().isNotEmpty) {
        await tester.tap(find.byTooltip('Abrir navegación'));
        await tester.pumpAndSettle();
        final opciones = tester.widgetList<CheckedPopupMenuItem<int>>(
          find.byType(CheckedPopupMenuItem<int>),
        );
        expect(opciones.map((opcion) => (opcion.child! as Text).data), [
          'Inicio',
          'Reservar orden',
          'Historia clínica',
          'Reservas',
          'Mis pases',
          'Novedades',
        ]);
        expect(opciones.where((opcion) => opcion.checked).single.value, 2);
        await tester.tap(
          find.widgetWithText(CheckedPopupMenuItem<int>, 'Historia clínica'),
        );
      } else {
        expect(
          find.byType(TextButton),
          findsNWidgets(
            SeccionPaciente.values.where((s) => s.cuenta == null).length,
          ),
        );
        final seleccion = tester.widget<Semantics>(
          find
              .ancestor(
                of: find.text('Historia clínica'),
                matching: find.byType(Semantics),
              )
              .first,
        );
        expect(seleccion.properties.selected, isTrue);
        final inicio = tester.widget<Semantics>(
          find
              .ancestor(
                of: find.text('Inicio'),
                matching: find.byType(Semantics),
              )
              .first,
        );
        expect(inicio.properties.selected, isFalse);
        await tester.tap(find.text('Historia clínica'));
      }
      await tester.pumpAndSettle();

      expect(destino, SeccionPaciente.historiaClinica);
      expect(tester.takeException(), isNull);
    });
  }

  // Pantalla pública: el inicio de sesión va EMBEBIDO en el hero (ya no es
  // un pop-up) y «Registrarse» se abre desde el enlace de la tarjeta.
  for (final ancho in [320.0, 1280.0]) {
    testWidgets('Inicio muestra el login embebido en $ancho', (tester) async {
      await tester.binding.setSurfaceSize(Size(ancho, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final router = crearAppRouter(ubicacionInicial: RutaApp.inicio.path);
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();
      expect(find.byType(NavbarPublica), findsOneWidget);
      expect(find.byKey(const ValueKey('medisync-logo')), findsOneWidget);
      expect(
        find.text('Gestión médica inteligente y conectada'),
        findsOneWidget,
      );

      // El login está en la página: sin pop-up, sin ✕ y sin «Recordarme».
      expect(find.byType(Dialog), findsNothing);
      expect(find.byType(IniciarSesionView), findsOneWidget);
      expect(find.byTooltip('Cerrar'), findsNothing);
      expect(find.text('Recordarme'), findsNothing);
      expect(find.byType(Checkbox), findsNothing);
      expect(find.byType(NavbarAdmin), findsNothing);
      expect(find.byType(Form), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(2));

      // La validación local corre sin tocar la red ni cambiar la URI.
      await tester.ensureVisible(find.text('Ingresar'));
      await tester.tap(find.text('Ingresar'));
      await tester.pumpAndSettle();
      expect(find.text('Ingresa un correo válido.'), findsOneWidget);
      expect(find.text('Ingresa una contraseña.'), findsOneWidget);
      expect(router.routeInformationProvider.value.uri.path, '/');

      // La contraseña se puede mostrar y volver a ocultar.
      bool oculta() =>
          tester.widget<TextField>(find.byType(TextField).at(1)).obscureText;
      expect(oculta(), isTrue);
      await tester.ensureVisible(find.byTooltip('Mostrar contraseña'));
      await tester.tap(find.byTooltip('Mostrar contraseña'));
      await tester.pumpAndSettle();
      expect(oculta(), isFalse);
      await tester.tap(find.byTooltip('Ocultar contraseña'));
      await tester.pumpAndSettle();
      expect(oculta(), isTrue);
      expect(tester.takeException(), isNull);
    });
  }

  for (final ancho in [320.0, 1280.0]) {
    testWidgets('Inicio abre y cierra Registrarse en $ancho', (tester) async {
      await tester.binding.setSurfaceSize(Size(ancho, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.claro, home: const InicioView()),
      );

      expect(find.byType(NavbarPublica), findsOneWidget);
      expect(find.byType(NavbarAdmin), findsNothing);
      // La barra ya no ofrece «Iniciar sesión» ni «Registrarse».
      // (Se busca dentro de la barra: la tarjeta de ingreso del inicio
      // tiene su propio título «Iniciar sesión».)
      final barra = find.byType(NavbarPublica);
      expect(
        find.descendant(of: barra, matching: find.text('Iniciar sesión')),
        findsNothing,
      );
      expect(
        find.descendant(of: barra, matching: find.text('Registrarse')),
        findsNothing,
      );

      Future<void> abrirRegistro() async {
        await tester.ensureVisible(find.text('Regístrate'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Regístrate'));
        await tester.pumpAndSettle();
      }

      final formularioRegistro = find.descendant(
        of: find.byType(RegistroView),
        matching: find.byType(Form),
      );
      final camposRegistro = find.descendant(
        of: find.byType(RegistroView),
        matching: find.byType(TextFormField),
      );

      await abrirRegistro();
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.byType(RegistroView), findsOneWidget);
      expect(formularioRegistro, findsOneWidget);
      final formulario = tester.state<FormState>(formularioRegistro);
      expect(camposRegistro, findsNWidgets(4));
      await tester.enterText(camposRegistro.first, 'Dato de prueba');

      await tester.tap(find.byTooltip('Cerrar'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(find.byType(IniciarSesionView), findsOneWidget);

      // Reabrir arranca con estado limpio (nueva instancia del formulario).
      await abrirRegistro();
      final nuevoFormulario = tester.state<FormState>(formularioRegistro);
      expect(identical(formulario, nuevoFormulario), isFalse);
      expect(
        tester
            .widgetList<TextField>(
              find.descendant(
                of: find.byType(RegistroView),
                matching: find.byType(TextField),
              ),
            )
            .every((campo) => campo.controller!.text.isEmpty),
        isTrue,
      );
      await tester.tapAt(const Offset(5, 100));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  for (final ancho in [320.0, 1280.0]) {
    testWidgets('La pantalla pública permite desplazarse en $ancho', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(ancho, 350));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.claro, home: const InicioView()),
      );

      await tester.scrollUntilVisible(
        find.text('No hay novedades institucionales disponibles.'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Últimas novedades'), findsOneWidget);
      expect(
        find
            .text('No hay novedades institucionales disponibles.')
            .hitTestable(),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }

  for (final ancho in [320.0, 1280.0]) {
    testWidgets('NavbarPublica navega por secciones en $ancho', (tester) async {
      await tester.binding.setSurfaceSize(Size(ancho, 350));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.claro, home: const InicioView()),
      );

      // «Servicios» y «Soporte» se quitaron; queda la píldora «Contacto».
      expect(find.text('Servicios'), findsNothing);
      expect(find.text('Soporte'), findsNothing);
      expect(find.text('Contacto y Soporte'), findsNothing);
      expect(find.text('Contacto'), findsOneWidget);
      expect(
        find.ancestor(
          of: find.text('Contacto'),
          matching: find.byType(FilledButton),
        ),
        findsOneWidget,
      );

      // Extendida (como el mockup): logo dentro del ancho del contenido y
      // enlaces juntos y pegados a la píldora, todos con la misma letra.
      if (ancho >= 1280) {
        // Por encima del ancho de diseño la página se amplía entera.
        final escala = (ancho / AppTheme.anchoDisenoPublico).clamp(
          1.0,
          AppTheme.escalaMaximaPublica,
        );
        final margenLateral =
            (ancho - AppTheme.anchoContenidoPublico(ancho / escala) * escala) /
            2;
        expect(
          tester.getTopLeft(find.byKey(const ValueKey('medisync-logo'))).dx,
          greaterThanOrEqualTo(margenLateral),
        );
        final entreEnlaces =
            tester.getTopLeft(find.text('Novedades')).dx -
            tester.getTopRight(find.text('Inicio')).dx;
        final hastaPildora =
            tester.getTopLeft(find.text('Contacto')).dx -
            tester.getTopRight(find.text('Novedades')).dx;
        expect(
          entreEnlaces,
          closeTo(AppTheme.paddingEnlaceBarraPublica * 2 * escala, 0.5),
        );
        expect(
          hastaPildora,
          closeTo(
            (AppTheme.paddingEnlaceBarraPublica * 2 +
                    AppTheme.paddingPildoraBarraPublica +
                    // Botones de idioma y de modo oscuro.
                    kMinInteractiveDimension * 2) *
                escala,
            0.5,
          ),
        );
        for (final texto in ['Inicio', 'Novedades', 'Contacto']) {
          expect(tester.widget<Text>(find.text(texto)).style, isNull);
          expect(
            tester.getSize(find.text(texto)).height,
            tester.getSize(find.text('Inicio')).height,
          );
        }
      }

      final novedades = find.text(
        'No hay novedades institucionales disponibles.',
      );
      final menu = find.byTooltip('Abrir navegación');
      // En el menú compacto se pulsa el ítem; extendida, el botón de texto.
      final compacta = menu.evaluate().isNotEmpty;
      Finder opcion(String texto) => compacta
          ? find.widgetWithText(CheckedPopupMenuItem<Object>, texto)
          : find.text(texto);
      expect(novedades.hitTestable(), findsNothing);
      if (menu.evaluate().isNotEmpty) {
        expect(ancho, lessThan(1280));
        await tester.tap(menu);
        await tester.pumpAndSettle();
      }
      await tester.tap(opcion('Novedades'));
      await tester.pumpAndSettle();
      expect(novedades.hitTestable(), findsOneWidget);

      if (menu.evaluate().isNotEmpty) {
        await tester.tap(menu);
        await tester.pumpAndSettle();
      }
      await tester.tap(opcion('Inicio'));
      await tester.pumpAndSettle();
      expect(novedades.hitTestable(), findsNothing);

      // «Contacto» todavía no tiene pantalla: avisa «Próximamente».
      await tester.tap(find.text('Contacto'));
      await tester.pumpAndSettle();
      expect(find.text('Próximamente'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  // La pantalla pública se ve con las mismas proporciones en cualquier
  // resolución de escritorio (p. ej. 2K): los botones de la barra quedan a
  // la derecha, alineados con el borde derecho de la tarjeta de login.
  testWidgets('La pantalla pública conserva sus proporciones', (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final proporciones = <double, List<double>>{};
    for (final ancho in [2000.0, 2560.0, 3840.0]) {
      await tester.binding.setSurfaceSize(Size(ancho, ancho * 0.55));
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.claro, home: const InicioView()),
      );
      await tester.pumpAndSettle();

      final pildora = find.ancestor(
        of: find.text('Contacto'),
        matching: find.byType(FilledButton),
      );
      final tarjeta = find.byType(IniciarSesionView);
      expect(
        tester.getTopRight(pildora).dx,
        closeTo(tester.getTopRight(tarjeta).dx, 1),
      );
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('medisync-logo'))).dx,
        closeTo(tester.getTopLeft(find.text('Últimas novedades')).dx, 1),
      );

      proporciones[ancho] = [
        tester.getTopLeft(find.byKey(const ValueKey('medisync-logo'))).dx /
            ancho,
        tester.getTopRight(pildora).dx / ancho,
        tester.getRect(tarjeta).width / ancho,
        tester
                .getRect(find.text('Gestión médica inteligente y conectada'))
                .height /
            ancho,
      ];
      expect(tester.takeException(), isNull);
    }
    for (final ancho in [2560.0, 3840.0]) {
      for (var i = 0; i < proporciones[ancho]!.length; i++) {
        expect(
          proporciones[ancho]![i],
          closeTo(proporciones[2000.0]![i], 1e-3),
        );
      }
    }
  });

  // El contenido ocupa casi todo el ancho (márgenes de ~9%, como el mockup)
  // y el texto del hero no se pega a la tarjeta de login ni al bloque azul.
  for (final ancho in [1280.0, 1920.0, 2560.0]) {
    testWidgets('El hero es ancho y deja aire junto al login en $ancho', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(ancho, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.claro, home: const InicioView()),
      );
      await tester.pumpAndSettle();

      final escala = (ancho / AppTheme.anchoDisenoPublico).clamp(
        1.0,
        AppTheme.escalaMaximaPublica,
      );
      final titulo = tester.getRect(
        find.text('Gestión médica inteligente y conectada'),
      );
      final tarjeta = tester.getRect(find.byType(IniciarSesionView));
      expect(
        tarjeta.left - titulo.right,
        greaterThanOrEqualTo(AppTheme.separacionMinimaHeroLogin * escala - 1),
      );
      final logo = tester.getRect(find.byKey(const ValueKey('medisync-logo')));
      expect(logo.left / ancho, lessThan(0.11));
      expect((ancho - tarjeta.right) / ancho, lessThan(0.11));
      expect(tester.takeException(), isNull);
    });
  }

  // «Novedades» de la barra abre su propia página (misma barra) e «Inicio»
  // vuelve a la landing.
  for (final ancho in [320.0, 1280.0]) {
    testWidgets('La barra pública navega entre Inicio y Novedades en $ancho', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(ancho, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final router = crearAppRouter(ubicacionInicial: RutaApp.inicio.path);
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();
      String ruta() => router.routerDelegate.currentConfiguration.uri.path;

      Future<void> pulsar(String texto) async {
        final menu = find.byTooltip('Abrir navegación');
        if (menu.evaluate().isNotEmpty) {
          await tester.tap(menu);
          await tester.pumpAndSettle();
          await tester.tap(
            find.widgetWithText(CheckedPopupMenuItem<Object>, texto),
          );
        } else {
          await tester.tap(find.text(texto));
        }
        await tester.pumpAndSettle();
      }

      await pulsar('Novedades');
      expect(ruta(), RutaApp.novedades.path);
      expect(find.byType(InicioView), findsNothing);
      expect(find.text('Noticias de la institución.'), findsOneWidget);
      expect(
        tester.widget<NavbarPublica>(find.byType(NavbarPublica)).seccionActual,
        SeccionPublica.novedades,
      );

      await pulsar('Inicio');
      expect(ruta(), RutaApp.inicio.path);
      expect(find.byType(InicioView), findsOneWidget);
      expect(find.text('Últimas novedades'), findsOneWidget);

      // Y se puede volver a ir.
      await pulsar('Novedades');
      expect(ruta(), RutaApp.novedades.path);
      expect(tester.takeException(), isNull);
    });
  }

  // Estilo del mockup: tarjeta de login translúcida («de vidrio»), botón
  // «Ingresar» con fundido de colores y paleta teal / azul marino.
  testWidgets('El login del inicio es de vidrio y usa la paleta pública', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.claro, home: const InicioView()),
    );
    await tester.pumpAndSettle();

    // Tarjeta translúcida con el fondo desenfocado detrás.
    final vidrio = find.byKey(const ValueKey('tarjeta-login-vidrio'));
    expect(vidrio, findsOneWidget);
    expect(
      find.ancestor(of: vidrio, matching: find.byType(BackdropFilter)),
      findsOneWidget,
    );
    // Fundido translúcido: más opaco arriba a la izquierda que abajo a la
    // derecha.
    final fondo =
        (tester.widget<Container>(vidrio).decoration! as BoxDecoration)
                .gradient!
            as LinearGradient;
    expect(fondo, AppTheme.degradadoTarjetaVidrio);
    expect(fondo.colors.every((color) => color.a < 1), isTrue);
    expect(fondo.colors.first.a, greaterThan(fondo.colors.last.a));

    // Botón «Ingresar» (ya no «Ingresar al Sistema») con fundido.
    expect(find.text('Ingresar al Sistema'), findsNothing);
    final boton = find.ancestor(
      of: find.text('Ingresar'),
      matching: find.byType(BotonDegradado),
    );
    expect(boton, findsOneWidget);
    final degradado = find.descendant(
      of: boton,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            (widget.decoration as BoxDecoration).gradient ==
                AppTheme.degradadoBotonPublico,
      ),
    );
    expect(degradado, findsOneWidget);

    // Paleta: píldora «Contacto» azul marino, enlace activo y acentos teal.
    final pildora = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('Contacto'),
        matching: find.byType(FilledButton),
      ),
    );
    expect(
      pildora.style!.backgroundColor!.resolve({}),
      AppTheme.publicoAzulMarino,
    );
    final inicio = tester.widget<TextButton>(
      find.ancestor(of: find.text('Inicio'), matching: find.byType(TextButton)),
    );
    expect(
      inicio.style!.foregroundColor!.resolve({}),
      AppTheme.publicoTealOscuro,
    );
    expect(
      Theme.of(tester.element(find.text('Ingresar'))).colorScheme.primary,
      AppTheme.publicoTealOscuro,
    );
    expect(tester.takeException(), isNull);
  });

  // «Registrate»: se nota al pasar el mouse (manito y subrayado) y está a
  // la misma altura que «¿Todavía no tiene cuenta?».
  testWidgets('«Registrate» reacciona al mouse y está alineado', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.claro, home: const InicioView()),
    );
    await tester.pumpAndSettle();

    final enlace = find.text('Regístrate');
    TextDecoration? decoracion() =>
        tester.widget<Text>(enlace).style!.decoration;
    expect(decoracion(), TextDecoration.none);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(enlace));
    await tester.pumpAndSettle();
    expect(decoracion(), TextDecoration.underline);
    expect(
      RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
      SystemMouseCursors.click,
    );

    await mouse.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    expect(decoracion(), TextDecoration.none);

    // Nivelado: el enlace se apoya en la línea base de la frase (alineado
    // por el borde inferior quedaba unos px más arriba) y con la misma
    // letra y altura de línea.
    final frase = tester.widget<RichText>(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText &&
            widget.text.toPlainText().startsWith('¿Todavía no tienes cuenta?'),
      ),
    );
    final spans = <WidgetSpan>[];
    frase.text.visitChildren((hijo) {
      if (hijo is WidgetSpan) spans.add(hijo);
      return true;
    });
    final span = spans.single;
    expect(span.alignment, PlaceholderAlignment.baseline);
    expect(span.baseline, TextBaseline.alphabetic);
    final estiloEnlace = tester.widget<Text>(enlace).style!;
    expect(estiloEnlace.fontSize, AppTheme.textoPieRegistro.fontSize);
    expect(estiloEnlace.height, AppTheme.textoPieRegistro.height);
    expect(tester.takeException(), isNull);
  });

  // «¿Olvidó su contraseña?» se comporta igual que «Registrate» y los
  // textos de la tarjeta usan colores más vivos / contrastados.
  testWidgets('Login del inicio: enlaces vivos y tarjeta más ancha', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.claro, home: const InicioView()),
    );
    await tester.pumpAndSettle();

    final olvide = find.text('¿Olvidaste tu contraseña?');
    Text texto(Finder finder) => tester.widget<Text>(finder);
    // Ya no es un botón con fondo gris al pasar el mouse: es un enlace.
    expect(
      find.ancestor(of: olvide, matching: find.byType(TextButton)),
      findsNothing,
    );
    expect(texto(olvide).style!.decoration, TextDecoration.none);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(olvide));
    await tester.pumpAndSettle();
    expect(texto(olvide).style!.decoration, TextDecoration.underline);
    expect(
      RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
      SystemMouseCursors.click,
    );
    await mouse.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    expect(texto(olvide).style!.decoration, TextDecoration.none);

    // Colores vivos: enlaces en teal saturado, la frase del pie en el texto
    // oscuro y las etiquetas / íconos de los campos también oscuros.
    expect(texto(olvide).style!.color, AppTheme.publicoTealVivo);
    expect(
      texto(find.text('Regístrate')).style!.color,
      AppTheme.publicoTealVivo,
    );
    final pie = tester.widget<RichText>(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText &&
            widget.text.toPlainText().startsWith('¿Todavía no tienes cuenta?'),
      ),
    );
    // `Text.rich` envuelve la frase en un span con el estilo por defecto;
    // el color propio está en el span de la frase (primer hijo).
    final frase = (pie.text as TextSpan).children!.first as TextSpan;
    expect(frase.style!.color, AppTheme.texto);
    final temaCampos = Theme.of(
      tester.element(find.byType(TextFormField).first),
    ).inputDecorationTheme;
    expect(temaCampos.labelStyle!.color, AppTheme.texto);
    expect(temaCampos.prefixIconColor, AppTheme.texto);

    // Tarjeta más ancha (entran correos largos), alineada a la derecha.
    final tarjeta = tester.getRect(find.byType(IniciarSesionView));
    final escala = (1280 / AppTheme.anchoDisenoPublico).clamp(
      1.0,
      AppTheme.escalaMaximaPublica,
    );
    expect(tarjeta.width, closeTo(AppTheme.anchoTarjetaLoginHero * escala, 1));
    expect(AppTheme.anchoTarjetaLoginHero, greaterThan(360));
    expect(tester.takeException(), isNull);
  });

  // Los descriptores del hero son informativos: no son botones.
  testWidgets('Los descriptores del hero no son interactivos', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.claro, home: const InicioView()),
    );
    for (final texto in [
      'Historias clínicas',
      'Reservar consultas',
      'Telemedicina',
    ]) {
      expect(find.text(texto), findsOneWidget);
      expect(
        find.ancestor(
          of: find.text(texto),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is InkWell ||
                widget is GestureDetector ||
                widget is ButtonStyleButton,
          ),
        ),
        findsNothing,
      );
    }
    expect(find.byType(ActionChip), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
