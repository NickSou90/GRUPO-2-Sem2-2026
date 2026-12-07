import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/data/repositories/anuncio_repo.dart';
import 'package:medisync/data/repositories/reserva_repo_mock.dart';
import 'package:medisync/domain/models/anuncio.dart';
import 'package:medisync/domain/models/sesion.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/routing/rutas_roles.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/compartidas/novedades/novedades_view_model.dart';
import 'package:medisync/data/services/sesion_actual.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/movil/plataforma_cliente.dart';

/// Repositorio de anuncios falso para la landing de las pruebas (estado
/// vacío SIN error post-merge: el default HTTP respondería 400 en el host
/// y la landing pintaría el banner de error en lugar del vacío).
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

/// §2.5 del plan móvil 1 (M3): guard del portal del paciente.
///
/// `esClienteMovil` es `const` (host de pruebas: kIsWeb == false → móvil);
/// `guardPortalPaciente` recibe `clienteMovil` como parámetro con la
/// constante por default, igual que `seleccionarShellPaciente` (plan 0).
/// El lado `clienteMovil: false` (WEB) se prueba con la función pura: sin
/// sesión iniciada (p. ej. después de recargar la página) o con otro
/// perfil, la web vuelve al portal público, donde está el pop-up de login.
class _SesionActualEspia extends SesionActual {
  final guardadas = <Sesion>[];

  @override
  void guardar(Sesion sesion) {
    guardadas.add(sesion);
    super.guardar(sesion);
  }
}

Sesion _sesion(Perfil perfil) => Sesion(
  tokenAcceso: 'token-de-prueba',
  tokenRefresco: null,
  usuarioId: 'usuario-0001',
  correo: 'usuario.de.prueba@medisync.com',
  nombreCompleto: 'usuario.de.prueba',
  perfil: perfil,
);

void main() {
  group('guardPortalPaciente (función pura, §2.5)', () {
    test('Sin sesion (modo demo/test) NUNCA redirige', () {
      expect(guardPortalPaciente(sesion: null), isNull);
      expect(
        guardPortalPaciente(sesion: null, clienteMovil: false),
        isNull,
      );
    });

    test('WEB sin sesión iniciada u otro perfil → portal público (/)', () {
      // Sesión REAL vacía: pasa al recargar la página (vive en memoria).
      final vacia = SesionActual();
      addTearDown(vacia.dispose);
      expect(
        guardPortalPaciente(sesion: vacia, clienteMovil: false),
        RutaApp.inicio.path,
      );

      final medico = SesionActual();
      addTearDown(medico.dispose);
      medico.guardar(_sesion(Perfil.MEDICO));
      expect(
        guardPortalPaciente(sesion: medico, clienteMovil: false),
        RutaApp.inicio.path,
      );
    });

    test('WEB con sesión PACIENTE → sin redirección', () {
      final paciente = SesionActual();
      addTearDown(paciente.dispose);
      paciente.guardar(_sesion(Perfil.PACIENTE));
      expect(guardPortalPaciente(sesion: paciente, clienteMovil: false), isNull);
    });

    test('Móvil con SesionActual vacía → /iniciar-sesion', () {
      final vacia = SesionActual();
      addTearDown(vacia.dispose);
      expect(
        guardPortalPaciente(sesion: vacia, clienteMovil: true),
        RutaApp.iniciarSesion.path,
      );
    });

    test('Móvil con sesión de otro perfil → portal público (/)', () {
      for (final perfil in [Perfil.MEDICO, Perfil.FUNCIONARIO, Perfil.ADMINISTRADOR]) {
        final sesionActual = SesionActual();
        addTearDown(sesionActual.dispose);
        sesionActual.guardar(_sesion(perfil));
        expect(
          guardPortalPaciente(sesion: sesionActual, clienteMovil: true),
          RutaApp.inicio.path,
          reason: 'El perfil $perfil no entra al portal del paciente',
        );
      }
    });

    test('Móvil con sesión PACIENTE → sin redirección', () {
      final sesionActual = SesionActual();
      addTearDown(sesionActual.dispose);
      sesionActual.guardar(_sesion(Perfil.PACIENTE));
      expect(guardPortalPaciente(sesion: sesionActual, clienteMovil: true), isNull);
    });
  });

  group('guardPortalPaciente a través del router (crearAppRouter)', () {
    testWidgets('Sin sesion pasada a crearAppRouter: modo demo SIN guard', (
      tester,
    ) async {
      expect(esClienteMovil, isTrue);
      final modelo = NovedadesViewModel();
      addTearDown(modelo.dispose);
      // Mock demo explícito (default HTTP tras el swap de la fase de
      // conexión, plan §2.1): el test fija el portal demo SIN guard.
      final router = crearAppRouter(
        ubicacionInicial: RutaApp.paciente.path,
        novedades: modelo,
        repositorioReservas: ReservaRepoMock(),
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();
      // Contrato fijado por rutas_paciente_movil_test: el portal queda
      // abierto en modo demo (el guard exige sesión REAL inyectada).
      expect(router.routeInformationProvider.value.uri.path, '/paciente');
      expect(find.text('¿Qué necesitas hacer?'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Con SesionActual vacía: /paciente redirige a /iniciar-sesion '
        '(permite reloguear después de un logout)', (tester) async {
      final sesionApp = _SesionActualEspia();
      addTearDown(sesionApp.dispose);
      final modelo = NovedadesViewModel();
      addTearDown(modelo.dispose);
      final router = crearAppRouter(
        ubicacionInicial: RutaApp.paciente.path,
        novedades: modelo,
        sesion: sesionApp,
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();

      expect(
        router.routeInformationProvider.value.uri.path,
        RutaApp.iniciarSesion.path,
      );
      expect(find.text('Te damos la bienvenida'), findsOneWidget);
      // El guard no toca nada del portal ni de la app: sin guardadas.
      expect(sesionApp.guardadas, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Con sesión vacía, volver a /paciente mantiene el redirect', (
      tester,
    ) async {
      final sesionApp = _SesionActualEspia();
      addTearDown(sesionApp.dispose);
      final modelo = NovedadesViewModel();
      addTearDown(modelo.dispose);
      final router = crearAppRouter(
        ubicacionInicial: RutaApp.iniciarSesion.path,
        novedades: modelo,
        sesion: sesionApp,
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();
      expect(find.text('Te damos la bienvenida'), findsOneWidget);

      router.goNamed(RutaApp.paciente.name);
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        RutaApp.iniciarSesion.path,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('Con sesión PACIENTE: el portal del paciente abre directo', (
      tester,
    ) async {
      final sesionApp = _SesionActualEspia();
      addTearDown(sesionApp.dispose);
      sesionApp.guardar(_sesion(Perfil.PACIENTE));
      final modelo = NovedadesViewModel();
      addTearDown(modelo.dispose);
      // Mock demo explícito (default HTTP tras el swap, plan §2.1).
      final router = crearAppRouter(
        ubicacionInicial: RutaApp.paciente.path,
        novedades: modelo,
        sesion: sesionApp,
        repositorioReservas: ReservaRepoMock(),
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, '/paciente');
      expect(find.text('¿Qué necesitas hacer?'), findsOneWidget);
      expect(find.text('Te damos la bienvenida'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Con sesión MEDICO: /paciente devuelve al portal público', (
      tester,
    ) async {
      final sesionApp = _SesionActualEspia();
      addTearDown(sesionApp.dispose);
      sesionApp.guardar(_sesion(Perfil.MEDICO));
      final modelo = NovedadesViewModel(repositorio: const _NovedadesVacias());
      addTearDown(modelo.dispose);
      final router = crearAppRouter(
        ubicacionInicial: RutaApp.paciente.path,
        novedades: modelo,
        sesion: sesionApp,
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();

      expect(
        router.routeInformationProvider.value.uri.path,
        RutaApp.inicio.path,
      );
      expect(
        find.text('No hay novedades institucionales disponibles.'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('medisync-logo-auth')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'El guard no alcanza al login: /iniciar-sesion es alcanzable con '
        'sesión activa (salir del portal → reloguear)', (tester) async {
      final sesionApp = _SesionActualEspia();
      addTearDown(sesionApp.dispose);
      sesionApp.guardar(_sesion(Perfil.PACIENTE));
      final modelo = NovedadesViewModel();
      addTearDown(modelo.dispose);
      // Mock demo explícito (default HTTP tras el swap, plan §2.1): el
      // portal monta antes de salir al login.
      final router = crearAppRouter(
        ubicacionInicial: RutaApp.paciente.path,
        novedades: modelo,
        sesion: sesionApp,
        repositorioReservas: ReservaRepoMock(),
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();
      expect(find.text('¿Qué necesitas hacer?'), findsOneWidget);

      // "Cerrar sesión" del portal (tile, M3) conduce acá sin ser botado
      // por el guard: el login está FUERA del shell.
      router.goNamed(RutaApp.iniciarSesion.name);
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        RutaApp.iniciarSesion.path,
      );
      expect(find.text('Te damos la bienvenida'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
