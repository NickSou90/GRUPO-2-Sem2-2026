import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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

/// Toca «Cerrar sesión» en la barra de cualquier rol.
Future<void> tocarCerrarSesion(WidgetTester tester) async {
  if (await _abrirMenuCuenta(tester)) {
    await tester.tap(
      find.widgetWithText(MenuItemButton, BarraPanel.textoCerrarSesion),
    );
    // MenuItemButton ejecuta la acción en el frame siguiente.
    await tester.pump();
  } else {
    await tester.tap(find.byTooltip('Cerrar sesión'));
  }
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
