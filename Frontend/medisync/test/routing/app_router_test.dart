import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:medisync/app.dart';
// Landing de novedades (móvil): falso del repo HTTP por defecto.
import 'package:medisync/data/repositories/anuncio_repo.dart';
import 'package:medisync/domain/models/anuncio.dart';
// Fase HTTP (web): spy del cierre de sesión.
import 'package:medisync/data/repositories/sesion_repo.dart';
import 'package:medisync/data/services/sesion_actual.dart';
import 'package:medisync/domain/models/sesion.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/paciente/movil/perfil/perfil_movil_view.dart';
import 'package:medisync/ui/compartidas/cuenta/marco_cuenta.dart';
import 'package:medisync/ui/compartidas/cuenta/preferencias_view.dart';
import 'package:medisync/ui/compartidas/cuenta/seccion_cuenta.dart';
import 'package:medisync/ui/componentes/confirmar_cierre_sesion.dart';
import 'package:medisync/ui/componentes/panel/barra_panel.dart';
import 'package:medisync/ui/compartidas/cuenta/seguridad_view.dart';
import 'package:medisync/ui/compartidas/novedades/novedades_view_model.dart';
import 'package:medisync/ui/administrador/componentes_admin/navbar_admin.dart';
import 'package:medisync/ui/medico/componentes/navbar_medico.dart';
import 'package:medisync/ui/funcionario/componentes/navbar_funcionario.dart';
import 'package:medisync/data/repositories/reserva_repo_mock.dart';
import 'package:medisync/ui/paciente/movil/componentes/menu_cuenta_movil.dart';
import 'package:medisync/ui/paciente/movil/shell_paciente_movil.dart';

import '../support/acciones_cuenta.dart';

/// Repositorio de anuncios falso para la landing de los tests: en el mundo
/// post-merge el modelo de novedades es HTTP por defecto — con el mock del
/// test la lista queda vacía SIN error, que es el estado que la landing
/// pinta con el texto del estado vacío.
class _NovedadesVacias implements AnuncioRepository {
  const _NovedadesVacias();

  @override
  Future<List<Anuncio>> listar() async => const [];

  @override
  Future<Anuncio> publicar({
    required String titulo,
    required String? texto,
    required List<ImagenAnuncioAdjunta> imagenes,
  }) => throw UnsupportedError('El falso del test no publica.');

  @override
  Future<Anuncio> editar({
    required int id,
    required String titulo,
    required String? texto,
    required List<String> rutasAEliminar,
    required List<ImagenAnuncioAdjunta> imagenesNuevas,
  }) => throw UnsupportedError('El falso del test no edita.');

  @override
  Future<void> eliminar(int id) =>
      throw UnsupportedError('El falso del test no elimina.');
}

NovedadesViewModel _novedadesVacias() =>
    NovedadesViewModel(repositorio: const _NovedadesVacias());

const _destinos = [
  // «Inicio de paciente» (web, NavbarPaciente) NO está en este dataset: en
  // el host de pruebas `esClienteMovil` es true y `/paciente` monta el shell
  // móvil (el lado web de esa ruta queda cubierto en
  // rutas_paciente_movil_test con `movil: false`).
  (titulo: 'Inicio de médico', ruta: RutaApp.medico, barra: NavbarMedico),
  (
    titulo: 'Inicio de funcionario',
    ruta: RutaApp.funcionario,
    barra: NavbarFuncionario,
  ),
  (
    titulo: 'Inicio de administrador',
    ruta: RutaApp.administrador,
    barra: NavbarAdmin,
  ),
];

class _SesionRepoSpy implements SesionRepo {
  var cierres = 0;

  @override
  Future<Sesion> iniciarSesion({
    required String correo,
    required String clave,
    String? codigo,
  }) => throw UnimplementedError();

  @override
  Future<void> cerrarSesion() async {
    cierres++;
  }
}

void main() {
  for (final ancho in [320.0, 1280.0]) {
    // M3 (plan móvil 1): MediSyncApp pasa su `SesionActual` al router; si
    // está vacía, el guard del portal (§2.5) manda el deep-link `/paciente`
    // al login móvil. El shell móvil del portal SIN guard (modo demo, sin
    // sesión real pasada) queda fijado por rutas_paciente_movil_test.
    testWidgets('Deep-link /paciente sin sesión conduce al login en $ancho', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(ancho, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const MediSyncApp());
      await tester.pumpAndSettle();

      final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
      router.goNamed(RutaApp.paciente.name);
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        RutaApp.iniciarSesion.path,
      );
      expect(find.text('Te damos la bienvenida'), findsOneWidget);
      expect(find.byType(ShellPacienteMovil), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  for (final ancho in [320.0, 1280.0]) {
    testWidgets('Las tres vistas de rol navegan y vuelven en $ancho', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(ancho, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const MediSyncApp());
      await tester.pumpAndSettle();

      for (final destino in _destinos) {
        // D-FE2: sin el bloque «Acceso temporal por rol», la entrada a los
        // shells es por login; el routing directo cubre el ciclo navegar/volver.
        GoRouter.of(tester.element(find.byType(Scaffold).first))
            .goNamed(destino.ruta.name);
        await tester.pumpAndSettle();
        expect(find.text(destino.titulo), findsOneWidget);
        expect(find.byType(destino.barra), findsOneWidget);
        final router = GoRouter.of(tester.element(find.text(destino.titulo)));
        expect(
          router.routeInformationProvider.value.uri.path,
          destino.ruta.path,
        );

        await tocarCerrarSesion(tester);
        await tester.pumpAndSettle();
        expect(router.routeInformationProvider.value.uri.path, '/');
      }
      expect(tester.takeException(), isNull);
    });
  }

  for (final destino in _destinos) {
    testWidgets('Cerrar sesión llama al backend para ${destino.titulo}', (
      tester,
    ) async {
      final sesion = SesionActual()
        ..guardar(
          const Sesion(
            tokenAcceso: 'token-de-prueba',
            tokenRefresco: null,
            usuarioId: 'usuario-1',
            correo: 'usuario@medisync.test',
            nombreCompleto: 'Usuario',
            perfil: Perfil.PACIENTE,
          ),
        );
      final repo = _SesionRepoSpy();
      final router = crearAppRouter(
        ubicacionInicial: destino.ruta.path,
        sesion: sesion,
        repositorioSesion: repo,
      );
      addTearDown(router.dispose);
      addTearDown(sesion.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      await tocarCerrarSesion(tester);
      await tester.pumpAndSettle();

      expect(repo.cierres, 1);
      expect(sesion.sesion, isNull);
      expect(router.routeInformationProvider.value.uri.path, '/');
    });

    testWidgets('Cancelar la confirmación no cierra la sesión para '
        '${destino.titulo}', (tester) async {
      final sesion = SesionActual()
        ..guardar(
          const Sesion(
            tokenAcceso: 'token-de-prueba',
            tokenRefresco: null,
            usuarioId: 'usuario-1',
            correo: 'usuario@medisync.test',
            nombreCompleto: 'Usuario',
            perfil: Perfil.PACIENTE,
          ),
        );
      final repo = _SesionRepoSpy();
      final router = crearAppRouter(
        ubicacionInicial: destino.ruta.path,
        sesion: sesion,
        repositorioSesion: repo,
      );
      addTearDown(router.dispose);
      addTearDown(sesion.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(BarraPanel.claveCuenta));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(MenuItemButton, BarraPanel.textoCerrarSesion),
      );
      await tester.pumpAndSettle();
      expect(find.text(ConfirmarCierreSesion.mensaje), findsOneWidget);
      await tester.tap(find.byKey(ConfirmarCierreSesion.claveCancelar));
      await tester.pumpAndSettle();

      expect(repo.cierres, 0);
      expect(sesion.sesion, isNotNull);
      expect(router.routeInformationProvider.value.uri.path, destino.ruta.path);
    });
  }

  testWidgets(
    'Paciente móvil: «Cerrar sesión» del menú del avatar cierra la sesión '
    'en el backend y vuelve al login móvil',
    (tester) async {
      final sesion = SesionActual()
        ..guardar(
          const Sesion(
            tokenAcceso: 'token-de-prueba',
            tokenRefresco: null,
            usuarioId: 'usuario-1',
            correo: 'usuario@medisync.test',
            nombreCompleto: 'Usuario Paciente',
            perfil: Perfil.PACIENTE,
          ),
        );
      final repo = _SesionRepoSpy();
      final novedades = _novedadesVacias();
      final router = crearAppRouter(
        ubicacionInicial: RutaApp.paciente.path,
        sesion: sesion,
        novedades: novedades,
        repositorioSesion: repo,
        repositorioReservas: ReservaRepoMock(),
      );
      addTearDown(router.dispose);
      addTearDown(sesion.dispose);
      addTearDown(novedades.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      expect(find.byType(ShellPacienteMovil), findsOneWidget);

      await tester.tap(find.byKey(MenuCuentaMovil.claveBoton));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(MenuCuentaMovil.claveCerrarSesion));
      await tester.pumpAndSettle();
      // Primero pide confirmación.
      expect(repo.cierres, 0);
      await tester.tap(find.byKey(ConfirmarCierreSesion.claveConfirmar));
      await tester.pumpAndSettle();

      expect(repo.cierres, 1);
      expect(sesion.sesion, isNull);
      expect(
        router.routeInformationProvider.value.uri.path,
        RutaApp.iniciarSesion.path,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Móvil: el avatar abre Seguridad y la fila de arriba cambia de pantalla',
    (tester) async {
      final sesion = SesionActual()
        ..guardar(
          const Sesion(
            tokenAcceso: 'token-de-prueba',
            tokenRefresco: null,
            usuarioId: 'usuario-1',
            correo: 'usuario@medisync.test',
            nombreCompleto: 'Usuario Paciente',
            perfil: Perfil.PACIENTE,
          ),
        );
      final novedades = _novedadesVacias();
      final router = crearAppRouter(
        ubicacionInicial: RutaApp.paciente.path,
        sesion: sesion,
        novedades: novedades,
        repositorioSesion: _SesionRepoSpy(),
        repositorioReservas: ReservaRepoMock(),
      );
      addTearDown(router.dispose);
      addTearDown(sesion.dispose);
      addTearDown(novedades.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      // En móvil las pantallas de la cuenta se apilan sobre Inicio (como
      // las pestañas), así que la URL no cambia: se verifica la pantalla.
      await tester.tap(find.byKey(MenuCuentaMovil.claveBoton));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(SeccionCuenta.seguridad.clave));
      await tester.pumpAndSettle();
      expect(find.byType(SeguridadView), findsOneWidget);
      // El título va en la cabecera del shell (y en la opción de arriba),
      // no repetido dentro de la vista.
      expect(find.text(SeguridadView.titulo), findsNWidgets(2));
      expect(
        find.descendant(
          of: find.byType(SeguridadView),
          matching: find.text(SeguridadView.titulo),
        ),
        findsNothing,
      );

      await tester.tap(
        find.byKey(MarcoCuenta.claveOpcion(SeccionCuenta.preferencias)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(PreferenciasView), findsOneWidget);

      await tester.tap(
        find.byKey(MarcoCuenta.claveOpcion(SeccionCuenta.perfil)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(PerfilMovilView), findsOneWidget);
      expect(find.byType(PreferenciasView), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  for (final destino in _destinos) {
    testWidgets('Acceso directo por URL a ${destino.ruta.path}', (
      tester,
    ) async {
      final router = crearAppRouter(ubicacionInicial: destino.ruta.path);
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      expect(find.text(destino.titulo), findsOneWidget);
      expect(find.byType(destino.barra), findsOneWidget);

      // Simula una actualización de URL enviada por el navegador.
      await router.routeInformationProvider.didPushRouteInformation(
        RouteInformation(uri: Uri.parse('/')),
      );
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Una URL desconocida permite volver al inicio', (tester) async {
    final router = crearAppRouter(ubicacionInicial: '/no-existe');
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('Página no encontrada'), findsOneWidget);
    await tester.tap(find.text('Volver al inicio público'));
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/');
    expect(tester.takeException(), isNull);
  });

  group(
    'Ubicación inicial por plataforma (plan Móvil 0 → M3 plan Móvil 1)',
    () {
      test('Móvil abre el login propio; la web el portal público', () {
        // M3: móvil → login móvil (`/iniciar-sesion`); la web mantiene el
        // upstream (login = pop-up de InicioView, sin ruta).
        expect(
          ubicacionInicialPorPlataforma(clienteMovil: true),
          '/iniciar-sesion',
        );
        expect(ubicacionInicialPorPlataforma(clienteMovil: false), '/');
      });

      testWidgets('El router por defecto (sin ubicación) abre el login móvil', (
        tester,
      ) async {
        final router = crearAppRouter();
        addTearDown(router.dispose);
        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();
        expect(
          router.routeInformationProvider.value.uri.path,
          RutaApp.iniciarSesion.path,
        );
        expect(find.text('Te damos la bienvenida'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('La web explícita mantiene el default histórico', (
        tester,
      ) async {
        final router = crearAppRouter(
          ubicacionInicial: ubicacionInicialPorPlataforma(clienteMovil: false),
          novedades: _novedadesVacias(),
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();
        expect(router.routeInformationProvider.value.uri.path, '/');
        expect(
          find.text('No hay novedades institucionales disponibles.'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets(
        'El móvil también puede arrancar explícito en el portal público',
        (tester) async {
          // La ubicación explícita gana sobre el default (contrato del plan 0);
          // el guard del portal (§2.5) solo actúa sobre el shell del paciente,
          // la landing pública no pide sesión.
          final router = crearAppRouter(
            ubicacionInicial: RutaApp.inicio.path,
            novedades: _novedadesVacias(),
          );
          addTearDown(router.dispose);
          await tester.pumpWidget(MaterialApp.router(routerConfig: router));
          await tester.pumpAndSettle();
          expect(router.routeInformationProvider.value.uri.path, '/');
          expect(
            find.text('No hay novedades institucionales disponibles.'),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        },
      );
    },
  );
}
