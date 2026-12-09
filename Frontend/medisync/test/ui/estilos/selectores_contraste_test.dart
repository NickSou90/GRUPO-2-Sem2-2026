// Contraste del texto de las CAJAS DE SELECCIÓN en ambos modos (fix visual
// móvil): el `DropdownButton` (wrapper `CampoSelector`) renderiza el valor
// seleccionado y los ítems del menú con `DefaultTextStyle(theme.titleMedium)`
// — si `titleMedium` no define color, el TextSpan pinta BLANCO y en modo
// claro el texto queda invisible sobre el campo (filtros de listados,
// selección de idioma, perfil…). El tema claro debe definir `titleMedium`
// con el token `AppTheme.texto` (simetría con el oscuro, que ya usa
// `paleta.texto`).
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/ui/componentes/campo_selector.dart';
import 'package:medisync/ui/estilos/app_theme.dart';

/// Color efectivo del texto renderizado de [finder]: estilo del propio
/// `Text` o, si no lo define, el `DefaultTextStyle` ambiental (es exactamente
/// el camino del dropdown: Text sin estilo + DefaultTextStyle(titleMedium)).
Color? _colorEfectivo(WidgetTester tester, Finder finder) {
  final Widget widget = tester.widget(finder);
  if (widget is Text && widget.style?.color != null) return widget.style!.color;
  return DefaultTextStyle.of(tester.element(finder)).style.color;
}

double _contraste(Color a, Color b) {
  double luminancia(Color c) {
    double canal(double v) =>
        v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    return 0.2126 * canal(c.r) + 0.7152 * canal(c.g) + 0.0722 * canal(c.b);
  }

  final l1 = luminancia(a);
  final l2 = luminancia(b);
  return (l1 > l2 ? l1 + 0.05 : l2 + 0.05) /
      (l1 > l2 ? l2 + 0.05 : l1 + 0.05);
}

Future<void> montar(WidgetTester tester, bool oscuro) async {
  await tester.binding.setSurfaceSize(const Size(400, 800));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: MaterialApp(
        theme: oscuro ? AppTheme.temaInicio(oscuro: true) : AppTheme.claro,
        home: Scaffold(
          body: CampoSelector<String>(
            etiqueta: 'Especialidad',
            items: const [
              OpcionSelector<String>('a', 'Cardiología'),
              OpcionSelector<String>('b', 'Dermatología'),
            ],
            valor: 'a',
            onChanged: (_) {},
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'modo claro: el texto del valor seleccionado es legible (NO blanco por fallback)',
    (tester) async {
      await montar(tester, false);
      // Primer 'Cardiología' del árbol = valor seleccionado del dropdown
      // cerrado (el segundo sólo existe con el menú abierto).
      final color = _colorEfectivo(tester, find.text('Cardiología').first);
      expect(
        color,
        isNotNull,
        reason: 'titleMedium debe definir color en claro',
      );
      expect(color, isNot(Colors.white));
      expect(
        _contraste(color!, AppTheme.superficie),
        greaterThanOrEqualTo(4.5),
        reason: 'legible sobre el fillColor del campo (superficie)',
      );
    },
  );

  testWidgets('modo claro: los ítems del MENÚ abierto son legibles', (
    tester,
  ) async {
    await montar(tester, false);
    await tester.tap(find.byType(CampoSelector<String>));
    await tester.pumpAndSettle();
    final color = _colorEfectivo(tester, find.text('Dermatología'));
    expect(color, isNotNull);
    expect(color, isNot(Colors.white));
    expect(
      _contraste(color!, AppTheme.superficie),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets('modo oscuro: el texto seleccionado usa el token de paleta '
      '(sin regresión)', (tester) async {
    await montar(tester, true);
    final color = _colorEfectivo(tester, find.text('Cardiología').first);
    expect(color, PaletaInicio.oscura.texto);
  });

  testWidgets('modo claro: el placeholder (hint) mantiene su estilo propio', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            body: CampoSelector<String>(
              etiqueta: 'Especialidad',
              items: const [OpcionSelector<String>('a', 'Cardiología')],
              textoVacio: 'Seleccione una especialidad',
              onChanged: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // El hint lo pinta el dropdown con `hintColor`/`hintStyle` — nunca el
    // blanco del fallback (textoSecundario en claro es azul-gris oscuro).
    final color = _colorEfectivo(
      tester,
      find.text('Seleccione una especialidad'),
    );
    expect(color, isNot(Colors.white));
  });
}
