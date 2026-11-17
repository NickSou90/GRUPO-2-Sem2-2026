import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/resumen_medico_repo.dart';
import 'package:medisync/data/services/sesion_actual.dart';
import 'package:medisync/domain/models/sesion.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/componentes/acciones_usuario.dart';
import 'package:medisync/ui/componentes/panel/barra_panel.dart';
import 'package:medisync/ui/componentes/panel/fondo_panel.dart';
import 'package:medisync/ui/componentes/panel/inicio_panel.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/medico/componentes/navbar_medico.dart';
import 'package:medisync/ui/medico/inicio/inicio_medico_view.dart';

import '../../routing/flujo_consulta_medica_test.dart' show agendaDePrueba;

class _ResumenFijo implements ResumenMedicoRepository {
  const _ResumenFijo(this.resumen);

  final ResumenMedico resumen;

  @override
  Future<ResumenMedico> obtener() async => resumen;
}

const _resumen = (
  turnosAsignados: 5,
  turnosHabilitados: 4,
  turnosHoy: 1,
  reservasActivas: 1250,
);

/// Módulos del inicio (todas las secciones salvo inicio y perfil, que va
/// en el menú de la cuenta).
final _modulos = [
  for (final seccion in SeccionMedico.values)
    if (seccion != SeccionMedico.inicio && seccion != SeccionMedico.perfil)
      seccion,
];

Future<void> _abrir(
  WidgetTester tester, {
  double ancho = 1280,
  SesionActual? sesion,
}) async {
  await tester.binding.setSurfaceSize(Size(ancho, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.claro,
      home: MarcoPanel(
        appBar: NavbarMedico(
          nombreUsuario: nombreParaBarra(sesion, NavbarMedico.nombrePorDefecto),
          onVerPerfil: () {},
        ),
        child: const InicioMedicoView(repositorio: _ResumenFijo(_resumen)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final ancho in [320.0, 420.0, 768.0, 1280.0, 1920.0]) {
    testWidgets('El inicio del médico no desborda y sus módulos navegan en '
        '$ancho', (tester) async {
      await tester.binding.setSurfaceSize(Size(ancho, 950));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final agenda = agendaDePrueba();
      addTearDown(agenda.seleccion.dispose);
      final router = crearAppRouter(
        ubicacionInicial: RutaApp.medico.path,
        agendaMedica: agenda,
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();

      expect(find.text(NavbarMedico.rotulo), findsOneWidget);
      expect(find.text(InicioMedicoView.titulo), findsOneWidget);
      expect(find.byType(FondoPanel), findsOneWidget);
      final inicio = find.byType(InicioMedicoView);
      for (final seccion in _modulos) {
        expect(
          find.descendant(of: inicio, matching: find.text(seccion.descripcion)),
          findsOneWidget,
        );
      }
      expect(tester.takeException(), isNull);

      for (final seccion in _modulos) {
        final acceso = find.byKey(ValueKey('acceso-medico-${seccion.name}'));
        await tester.ensureVisible(acceso);
        await tester.tap(acceso);
        await tester.pumpAndSettle();
        expect(
          router.routeInformationProvider.value.uri.path,
          seccion.ruta.path,
        );
        expect(tester.takeException(), isNull);
        router.goNamed(RutaApp.medico.name);
        await tester.pumpAndSettle();
      }
    });
  }

  testWidgets('Los indicadores muestran los totales', (tester) async {
    await _abrir(tester);

    expect(find.text('Turnos Asignados:'), findsOneWidget);
    expect(find.text('Reservas Activas:'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('1.250'), findsOneWidget);
    expect(find.text(InicioPanel.sinValor), findsNothing);
  });

  testWidgets('La cuenta muestra el nombre de la sesión y su menú', (
    tester,
  ) async {
    final sesion = SesionActual()
      ..guardar(
        const Sesion(
          tokenAcceso: 'token',
          tokenRefresco: null,
          usuarioId: 'u-3',
          correo: 'ana@medisync.test',
          nombreCompleto: 'Ana Pérez',
          perfil: Perfil.MEDICO,
        ),
      );
    addTearDown(sesion.dispose);
    await _abrir(tester, sesion: sesion);

    expect(find.text('Ana Pérez'), findsOneWidget);
    await tester.tap(find.byKey(BarraPanel.claveCuenta));
    await tester.pumpAndSettle();
    expect(find.text(BarraPanel.textoMiPerfil), findsOneWidget);
    expect(find.text(BarraPanel.textoCerrarSesion), findsOneWidget);
  });
}
