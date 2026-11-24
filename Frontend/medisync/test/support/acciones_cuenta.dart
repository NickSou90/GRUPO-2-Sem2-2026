import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/ui/compartidas/cuenta/seccion_cuenta.dart';
import 'package:medisync/ui/componentes/confirmar_cierre_sesion.dart';
import 'package:medisync/ui/componentes/panel/barra_panel.dart';

/// Abre el menú de la cuenta de los paneles (administrador, funcionario)
/// si está en pantalla; los demás roles muestran «Ver mi perfil» y «Cerrar
/// sesión» directo en la barra.
Future<bool> _abrirMenuCuenta(WidgetTester tester) async {
  final cuenta = find.byKey(BarraPanel.claveCuenta);
  if (cuenta.evaluate().isEmpty) return false;
  await tester.tap(cuenta);
  await tester.pumpAndSettle();
  return true;
}

/// Toca «Cerrar sesión» en la barra de cualquier rol y lo confirma en el
/// diálogo.
Future<void> tocarCerrarSesion(WidgetTester tester) async {
  if (await _abrirMenuCuenta(tester)) {
    await tester.tap(
      find.widgetWithText(MenuItemButton, BarraPanel.textoCerrarSesion),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ConfirmarCierreSesion.claveConfirmar));
    await tester.pump();
  } else {
    await tester.tap(find.byTooltip('Cerrar sesión'));
  }
}

/// Abre el menú de la cuenta, verifica que ofrece «Mi perfil»,
/// «Preferencias» y «Seguridad» (y ya no «Cambiar contraseña», que vive en
/// «Seguridad») y lo vuelve a cerrar.
Future<void> verificarMenuCuenta(WidgetTester tester) async {
  expect(await _abrirMenuCuenta(tester), isTrue);
  for (final seccion in SeccionCuenta.values) {
    expect(find.byKey(seccion.clave), findsOneWidget);
  }
  expect(find.text('Cambiar contraseña'), findsNothing);
  await tester.tap(find.byKey(BarraPanel.claveCuenta));
  await tester.pumpAndSettle();
}

/// Elige [seccion] en el menú de la cuenta de los paneles.
Future<void> tocarOpcionCuenta(
  WidgetTester tester,
  SeccionCuenta seccion,
) async {
  expect(await _abrirMenuCuenta(tester), isTrue);
  await tester.tap(find.byKey(seccion.clave));
  // MenuItemButton ejecuta la acción en el frame siguiente.
  await tester.pump();
}

/// Toca «Ver mi perfil» / «Mi perfil» en la barra de cualquier rol.
Future<void> tocarVerPerfil(WidgetTester tester) async {
  if (await _abrirMenuCuenta(tester)) {
    await tester.tap(
      find.widgetWithText(MenuItemButton, BarraPanel.textoMiPerfil),
    );
    await tester.pump();
  } else {
    await tester.tap(find.byTooltip('Ver mi perfil'));
  }
}
