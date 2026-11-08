import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/compartidas/iniciar_sesion/iniciar_sesion_view.dart';
import 'package:medisync/ui/paciente/registrarse/registro_view.dart';
import 'package:medisync/ui/compartidas/inicio/inicio_view.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/administrador/componentes_admin/navbar_admin.dart';
import 'package:medisync/ui/medico/componentes/navbar_medico.dart';
import 'package:medisync/ui/funcionario/componentes/navbar_funcionario.dart';
import 'package:medisync/ui/paciente/componentes/navbar_paciente.dart';
import 'package:medisync/ui/compartidas/componentes/navbar_publica.dart';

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
      await tester.tap(find.byTooltip('Cerrar sesión'));
      expect(cerroSesion, isTrue);
      expect(tester.takeException(), isNull);
    });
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
              seccionActual: SeccionMedico.otorgarPase,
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
          'Registrar consulta',
          'Otorgar pase',
          'Mis turnos',
          'Novedades',
        ]);
        expect(opciones.where((opcion) => opcion.checked).single.value, 2);
        await tester.tap(
          find.widgetWithText(CheckedPopupMenuItem<int>, 'Otorgar pase'),
        );
      } else {
        expect(
          find.byType(TextButton),
          findsNWidgets(SeccionMedico.values.length - 1),
        );
        final seleccion = tester.widget<Semantics>(
          find
              .ancestor(
                of: find.text('Otorgar pase'),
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
        await tester.tap(find.text('Otorgar pase'));
      }
      await tester.pumpAndSettle();

      expect(destino, SeccionMedico.otorgarPase);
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
          findsNWidgets(SeccionFuncionario.values.length - 1),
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
          'Reservas vigentes',
        ]);
        expect(opciones.where((opcion) => opcion.checked).single.value, 2);
        await tester.tap(
          find.widgetWithText(CheckedPopupMenuItem<int>, 'Historia clínica'),
        );
      } else {
        expect(
          find.byType(TextButton),
          findsNWidgets(SeccionPaciente.values.length - 1),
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

  // CU 1.1 M3: «Iniciar sesión» del navbar público ABRE UN POP-UP sobre la
  // landing (la ruta /iniciar-sesion ya no existe); «Registrarse» mantiene su
  // diálogo demo. Todo el flujo del login corre dentro del `Dialog`.
  for (final ancho in [320.0, 1280.0]) {
    testWidgets('Inicio abre el pop-up de Iniciar sesión en $ancho', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(ancho, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      // Landing pública EXPLÍCITA: el default ahora es por plataforma (M3
      // del plan móvil: en host el router abre el login móvil); el pop-up
      // web corre sobre la landing `/` como siempre (upstream).
      final router = crearAppRouter(ubicacionInicial: RutaApp.inicio.path);
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();
      expect(find.byType(NavbarPublica), findsOneWidget);
      expect(find.byKey(const ValueKey('medisync-logo')), findsOneWidget);

      await tester.tap(find.text('Iniciar sesión'));
      await tester.pumpAndSettle();

      // Pop-up: la URI NO cambia (sigue en la landing pública).
      expect(find.byType(Dialog), findsOneWidget);
      expect(router.routeInformationProvider.value.uri.path, '/');
      expect(find.text('Bienvenido'), findsOneWidget);
      // No se cuela el contenido de un rol detrás del login.
      expect(find.byType(NavbarAdmin), findsNothing);
      expect(find.byType(Form), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(2));

      // La validación local corre dentro del dialog: nada cruza a la red.
      // A 320px el botón puede requerir scroll.
      await tester.ensureVisible(find.text('Iniciar Sesión'));
      await tester.tap(find.text('Iniciar Sesión'));
      await tester.pumpAndSettle();
      expect(find.text('Ingresá un correo válido.'), findsOneWidget);
      expect(find.text('Ingresá una contraseña.'), findsOneWidget);

      // Escribir en los campos no cierra el pop-up.
      await tester.enterText(
        find.byType(TextFormField).first,
        'paciente@prueba.com',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'clave');
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.text('Bienvenido'), findsOneWidget);

      // ✕ cierra el pop-up y vuelve a la landing (a 320px puede requerir
      // scroll: la tarjeta creció con los chips y los errores de validación).
      await tester.ensureVisible(find.byTooltip('Cerrar'));
      await tester.tap(find.byTooltip('Cerrar'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(find.text('Novedades'), findsOneWidget);

      // Reabrir arranca con estado limpio (nueva instancia del formulario).
      await tester.tap(find.text('Iniciar sesión').hitTestable());
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.text('Bienvenido'), findsOneWidget);
      expect(
        tester
            .widgetList<TextField>(find.byType(TextField))
            .every((campo) => campo.controller!.text.isEmpty),
        isTrue,
      );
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
      expect(find.byKey(const ValueKey('medisync-logo')), findsOneWidget);
      expect(find.byType(NavbarAdmin), findsNothing);
      expect(find.text('Novedades'), findsOneWidget);
      expect(find.text('Iniciar sesión').hitTestable(), findsOneWidget);
      expect(find.text('Registrarse').hitTestable(), findsOneWidget);
      expect(find.byTooltip('Abrir navegación'), findsNothing);

      await tester.tap(find.text('Registrarse'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text('Registrarse'),
        ),
        findsOneWidget,
      );
      expect(find.byType(Form), findsOneWidget);
      expect(find.byType(RegistroView), findsOneWidget);
      expect(find.byType(IniciarSesionView), findsNothing);
      final formulario = tester.state<FormState>(find.byType(Form));
      expect(find.byType(TextFormField), findsNWidgets(4));
      expect(
        find.descendant(
          of: find.byType(RegistroView),
          matching: find.byType(Card),
        ),
        findsOneWidget,
      );
      await tester.enterText(
        find.byType(TextFormField).first,
        'Dato de prueba',
      );

      await tester.tap(find.byTooltip('Cerrar'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(find.text('Novedades'), findsOneWidget);

      await tester.tap(find.text('Registrarse'));
      await tester.pumpAndSettle();
      final nuevoFormulario = tester.state<FormState>(find.byType(Form));
      expect(identical(formulario, nuevoFormulario), isFalse);
      expect(
        tester
            .widgetList<TextField>(find.byType(TextField))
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
    testWidgets('La lista de novedades permite desplazarse en $ancho', (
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
      expect(
        find
            .text('No hay novedades institucionales disponibles.')
            .hitTestable(),
        findsOneWidget,
      );
      await tester.tap(find.text('Registrarse'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(
        find
            .text('No hay novedades institucionales disponibles.')
            .hitTestable(),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Inicio permite delegar el acceso al contenedor', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SeccionPublica? destino;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: InicioView(onSeleccionar: (seccion) => destino = seccion),
      ),
    );
    await tester.tap(find.text('Iniciar sesión'));
    expect(destino, SeccionPublica.iniciarSesion);
    expect(find.byType(Dialog), findsNothing);
  });
}
