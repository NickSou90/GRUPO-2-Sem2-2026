import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:medisync/app.dart';
import 'package:medisync/data/repositories/sesion_repo.dart';
import 'package:medisync/data/services/sesion_actual.dart';
import 'package:medisync/domain/models/sesion.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/administrador/componentes_admin/navbar_admin.dart';
import 'package:medisync/ui/funcionario/componentes/navbar_funcionario.dart';
import 'package:medisync/ui/medico/componentes/navbar_medico.dart';
import 'package:medisync/ui/paciente/componentes/navbar_paciente.dart';

const _destinos = [
  (titulo: 'Inicio de paciente', ruta: RutaApp.paciente, barra: NavbarPaciente),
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
  }) => throw UnimplementedError();

  @override
  Future<void> cerrarSesion() async {
    cierres++;
  }
}

void main() {
  for (final ancho in [320.0, 1280.0]) {
    testWidgets('Las cuatro vistas de rol navegan y vuelven en $ancho', (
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

        await tester.tap(find.byTooltip('Cerrar sesión'));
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

      await tester.tap(find.byTooltip('Cerrar sesión'));
      await tester.pumpAndSettle();

      expect(repo.cierres, 1);
      expect(sesion.sesion, isNull);
      expect(router.routeInformationProvider.value.uri.path, '/');
    });
  }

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
}
