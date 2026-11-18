import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/data/repositories/cuenta_repo.dart';
import 'package:medisync/data/services/sesion_actual.dart';
import 'package:medisync/domain/models/sesion.dart';
import 'package:medisync/ui/compartidas/perfil/cambiar_password_view.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/movil/componentes/menu_cuenta_movil.dart';

class _CuentaRepoFake implements CuentaRepo {
  @override
  Future<void> cambiarPassword({
    required String claveActual,
    required String claveNueva,
  }) async {}

  @override
  Future<void> solicitarRecuperacion({required String correo}) =>
      throw UnimplementedError();

  @override
  Future<void> restablecerPassword({
    required String token,
    required String claveNueva,
  }) => throw UnimplementedError();

  @override
  Future<void> activarCuenta({
    required String token,
    required String claveNueva,
  }) => throw UnimplementedError();
}

SesionActual _sesionPaciente() => SesionActual()
  ..guardar(
    const Sesion(
      tokenAcceso: 'token-de-prueba',
      tokenRefresco: null,
      usuarioId: 'usuario-1',
      correo: 'paciente@medisync.test',
      nombreCompleto: 'Ana Pérez',
      perfil: Perfil.PACIENTE,
    ),
  );

Future<void> _montar(
  WidgetTester tester, {
  required SesionActual sesion,
  VoidCallback? onVerPerfil,
  VoidCallback? onCerrarSesion,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.claro,
      home: Scaffold(
        appBar: AppBar(
          actions: [
            MenuCuentaMovil(
              sesion: sesion,
              onVerPerfil: onVerPerfil,
              onCerrarSesion: onCerrarSesion,
              repositorioCuenta: _CuentaRepoFake(),
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _abrirMenu(WidgetTester tester) async {
  await tester.tap(find.byKey(MenuCuentaMovil.claveBoton));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('El avatar abre el menú con las 3 opciones de la web', (
    tester,
  ) async {
    final sesion = _sesionPaciente();
    addTearDown(sesion.dispose);
    await _montar(tester, sesion: sesion);

    expect(find.text('Cerrar sesión'), findsNothing);
    await _abrirMenu(tester);

    expect(find.text('Mi perfil'), findsOneWidget);
    expect(find.text('Cambiar contraseña'), findsOneWidget);
    expect(find.text('Cerrar sesión'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('«Mi perfil» y «Cerrar sesión» llaman a sus callbacks', (
    tester,
  ) async {
    final sesion = _sesionPaciente();
    addTearDown(sesion.dispose);
    var perfiles = 0;
    var cierres = 0;
    await _montar(
      tester,
      sesion: sesion,
      onVerPerfil: () => perfiles++,
      onCerrarSesion: () => cierres++,
    );

    await _abrirMenu(tester);
    await tester.tap(find.byKey(MenuCuentaMovil.claveVerPerfil));
    await tester.pumpAndSettle();
    expect((perfiles, cierres), (1, 0));

    await _abrirMenu(tester);
    await tester.tap(find.byKey(MenuCuentaMovil.claveCerrarSesion));
    await tester.pumpAndSettle();
    expect((perfiles, cierres), (1, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('«Cambiar contraseña» abre el formulario en una hoja inferior', (
    tester,
  ) async {
    final sesion = _sesionPaciente();
    addTearDown(sesion.dispose);
    await _montar(tester, sesion: sesion);

    await _abrirMenu(tester);
    await tester.tap(find.byKey(MenuCuentaMovil.claveCambiarPassword));
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.byType(CambiarPasswordView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
