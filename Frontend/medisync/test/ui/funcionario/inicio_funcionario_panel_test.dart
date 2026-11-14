import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/resumen_funcionario_repo.dart';
import 'package:medisync/data/services/sesion_actual.dart';
import 'package:medisync/domain/models/sesion.dart';
import 'package:medisync/ui/componentes/panel/barra_panel.dart';
import 'package:medisync/ui/componentes/panel/inicio_panel.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/funcionario/componentes/funcionario_shell.dart';
import 'package:medisync/ui/funcionario/componentes/navbar_funcionario.dart';
import 'package:medisync/ui/funcionario/inicio/inicio_funcionario_view.dart';

class _ResumenFijo implements ResumenFuncionarioRepository {
  const _ResumenFijo(this.resumen);

  final ResumenFuncionario resumen;

  @override
  Future<ResumenFuncionario> obtener() async => resumen;
}

Future<void> _abrir(
  WidgetTester tester, {
  required ResumenFuncionarioRepository repositorio,
  double ancho = 1280,
  SesionActual? sesion,
}) async {
  await tester.binding.setSurfaceSize(Size(ancho, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.claro,
      home: FuncionarioShell(
        seccionActual: SeccionFuncionario.inicio,
        sesion: sesion,
        child: InicioFuncionarioView(repositorio: repositorio),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

const _resumen = (
  consultorios: 6,
  turnosHabilitados: 1240,
  turnosSuspendidos: 2,
  ordenesPorEmitir: null,
);

void main() {
  for (final ancho in [320.0, 420.0, 800.0, 1280.0, 1920.0]) {
    testWidgets('El inicio del funcionario no desborda en $ancho', (
      tester,
    ) async {
      await _abrir(
        tester,
        repositorio: const _ResumenFijo(_resumen),
        ancho: ancho,
      );

      expect(find.text(NavbarFuncionario.rotulo), findsOneWidget);
      expect(find.text(InicioFuncionarioView.titulo), findsOneWidget);
      for (final seccion in [
        SeccionFuncionario.altaTurno,
        SeccionFuncionario.suspenderTurno,
        SeccionFuncionario.habilitarTurno,
        SeccionFuncionario.turnosConsultorio,
        SeccionFuncionario.emitirOrden,
        SeccionFuncionario.novedades,
      ]) {
        expect(
          find.byKey(ValueKey('funcionario-modulo-${seccion.name}')),
          findsOneWidget,
        );
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Los indicadores muestran los totales', (tester) async {
    await _abrir(tester, repositorio: const _ResumenFijo(_resumen));

    expect(find.text('Turnos Habilitados:'), findsOneWidget);
    expect(find.text('6'), findsOneWidget);
    expect(find.text('1.240'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text(InicioPanel.sinValor), findsOneWidget);
  });

  testWidgets('La cuenta muestra el nombre de la sesión y su menú', (
    tester,
  ) async {
    final sesion = SesionActual()
      ..guardar(
        const Sesion(
          tokenAcceso: 'token',
          tokenRefresco: null,
          usuarioId: 'u-2',
          correo: 'rosa@medisync.test',
          nombreCompleto: 'Rosa Díaz',
          perfil: Perfil.FUNCIONARIO,
        ),
      );
    addTearDown(sesion.dispose);
    await _abrir(
      tester,
      repositorio: const _ResumenFijo(_resumen),
      sesion: sesion,
    );

    expect(find.text('Rosa Díaz'), findsOneWidget);
    await tester.tap(find.byKey(BarraPanel.claveCuenta));
    await tester.pumpAndSettle();
    expect(find.text(BarraPanel.textoMiPerfil), findsOneWidget);
    expect(find.text(BarraPanel.textoCerrarSesion), findsOneWidget);
  });
}
