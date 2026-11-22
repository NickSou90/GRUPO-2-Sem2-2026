import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/data/services/sesion_actual.dart';
import 'package:medisync/domain/models/sesion.dart';
import 'package:medisync/ui/compartidas/cuenta/seccion_cuenta.dart';
import 'package:medisync/ui/componentes/confirmar_cierre_sesion.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/movil/componentes/menu_cuenta_movil.dart';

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
  ValueChanged<SeccionCuenta>? onAbrirCuenta,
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
              onAbrirCuenta: onAbrirCuenta,
              onCerrarSesion: onCerrarSesion,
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
  testWidgets('El avatar abre el menú con las mismas opciones que la web', (
    tester,
  ) async {
    final sesion = _sesionPaciente();
    addTearDown(sesion.dispose);
    await _montar(tester, sesion: sesion);

    expect(find.text('Cerrar sesión'), findsNothing);
    await _abrirMenu(tester);

    expect(find.text('Mi perfil'), findsOneWidget);
    expect(find.text('Preferencias'), findsOneWidget);
    expect(find.text('Seguridad'), findsOneWidget);
    expect(find.text('Cerrar sesión'), findsOneWidget);
    // El cambio de contraseña vive en «Seguridad», ya no en el menú.
    expect(find.text('Cambiar contraseña'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cada opción de la cuenta abre su pantalla', (tester) async {
    final sesion = _sesionPaciente();
    addTearDown(sesion.dispose);
    final abiertas = <SeccionCuenta>[];
    var cierres = 0;
    await _montar(
      tester,
      sesion: sesion,
      onAbrirCuenta: abiertas.add,
      onCerrarSesion: () => cierres++,
    );

    for (final seccion in SeccionCuenta.values) {
      await _abrirMenu(tester);
      await tester.tap(find.byKey(seccion.clave));
      await tester.pumpAndSettle();
    }
    expect(abiertas, SeccionCuenta.values);
    expect(cierres, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('«Cerrar sesión» pide confirmación y, al confirmar, llama a '
      'su callback', (tester) async {
    final sesion = _sesionPaciente();
    addTearDown(sesion.dispose);
    final abiertas = <SeccionCuenta>[];
    var cierres = 0;
    await _montar(
      tester,
      sesion: sesion,
      onAbrirCuenta: abiertas.add,
      onCerrarSesion: () => cierres++,
    );

    await _abrirMenu(tester);
    await tester.tap(find.byKey(MenuCuentaMovil.claveCerrarSesion));
    await tester.pumpAndSettle();
    expect(find.text(ConfirmarCierreSesion.mensaje), findsOneWidget);
    expect(cierres, 0);

    await tester.tap(find.byKey(ConfirmarCierreSesion.claveConfirmar));
    await tester.pumpAndSettle();
    expect(abiertas, isEmpty);
    expect(cierres, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('«Cancelar» en la confirmación no cierra la sesión', (
    tester,
  ) async {
    final sesion = _sesionPaciente();
    addTearDown(sesion.dispose);
    var cierres = 0;
    await _montar(tester, sesion: sesion, onCerrarSesion: () => cierres++);

    await _abrirMenu(tester);
    await tester.tap(find.byKey(MenuCuentaMovil.claveCerrarSesion));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ConfirmarCierreSesion.claveCancelar));
    await tester.pumpAndSettle();

    expect(cierres, 0);
    expect(find.text(ConfirmarCierreSesion.mensaje), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
