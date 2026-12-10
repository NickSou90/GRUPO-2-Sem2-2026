import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/domain/models/consulta_clinica.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/movil/historia_clinica/componentes/tarjeta_consulta_historia.dart';

ConsultaClinica consultaLlena() => ConsultaClinica(
  id: 'cons-01',
  pacienteId: 'pac-01',
  medico: 'Dr. Orlando Fernández',
  especialidad: 'Terapia',
  fecha: DateTime(2026, 10, 29, 10, 30),
  motivo: 'Consulta de seguimiento de bienestar general.',
  diagnostico: 'Evolución favorable.',
  tratamiento: 'Continuar con pautas de higiene de sueño.',
  instrucciones: 'Mantener registro diario. Proximo control en 30 días.',
);

ConsultaClinica consultaParcial() => ConsultaClinica(
  id: 'cons-02',
  pacienteId: 'pac-01',
  medico: 'Dra. Laura Méndez',
  especialidad: 'Oftalmología',
  fecha: DateTime(2026, 10, 20, 9, 0),
  motivo: 'Control de visión.',
  diagnostico: 'Fatiga visual digital.',
);

/// Consulta HTTP del LISTADO (RF-12): fecha LocalDate (traeHora false),
/// campos clínicos vacíos (el swap no inventa).
ConsultaClinica consultaHttpBase() => ConsultaClinica(
  id: '77',
  pacienteId: '',
  medico: 'Dra. Elena Vignolo',
  especialidad: 'Cardiología',
  fecha: DateTime(2026, 10, 29),
  traeHora: false,
);

/// Detalle HTTP enriquecido (RF-13): los 4 campos con texto.
ConsultaClinica consultaHttpEnriquecida() => ConsultaClinica(
  id: '77',
  pacienteId: '',
  medico: 'Dra. Elena Vignolo',
  especialidad: 'Cardiología',
  fecha: DateTime(2026, 10, 29),
  motivo: 'Control de decisión.',
  diagnostico: 'Hipertensión leve.',
  tratamiento: 'Cambio de pautas.',
  instrucciones: 'Control en 30 días.',
  traeHora: false,
);

/// Detalle HTTP TODO vacío de campos: el tile muestra el vacío mini (§5.4).
ConsultaClinica consultaHttpVacia() => ConsultaClinica(
  id: '78',
  pacienteId: '',
  medico: 'Médico',
  especialidad: 'Consulta médica',
  fecha: DateTime(2026, 10, 29),
  traeHora: false,
);

/// Monto la tarjeta con los ESTADOS del detalle lazy (defaults vacíos:
/// sin estados = modo demo instantáneo, la forma que la vista llama).
Widget tarjetaLazy({
  required ConsultaClinica consulta,
  bool cargandoDetalle = false,
  String? errorDetalle,
  VoidCallback? onExpandir,
  VoidCallback? onReintentarDetalle,
}) => MaterialApp(
  theme: AppTheme.claro,
  home: Scaffold(
    body: SingleChildScrollView(
      child: TarjetaConsultaHistoria(
        consulta: consulta,
        onExpandir: onExpandir,
        cargandoDetalle: cargandoDetalle,
        errorDetalle: errorDetalle,
        onReintentarDetalle: onReintentarDetalle,
      ),
    ),
  ),
);

void main() {
  Widget tarjeteDe(ConsultaClinica consulta) => MaterialApp(
    theme: AppTheme.claro,
    home: Scaffold(
      body: SingleChildScrollView(
        child: TarjetaConsultaHistoria(consulta: consulta),
      ),
    ),
  );

  testWidgets('La tarjeta muestra ícono, badge "Realizada", fecha y médico', (
    tester,
  ) async {
    await tester.pumpWidget(tarjeteDe(consultaLlena()));

    expect(find.text('Terapia'), findsOneWidget);
    expect(find.text('Realizada'), findsOneWidget);
    expect(find.text('Fecha y hora'), findsOneWidget);
    expect(find.text('jueves 29 de octubre, 10:30 h'), findsOneWidget);
    expect(find.text('Médico'), findsOneWidget);
    expect(find.text('Dr. Orlando Fernández'), findsOneWidget);
    // El colapsable está presente (tiene los 4 campos).
    expect(find.text('Ver detalles'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sin campos clínicos no hay colapsable con errores', (
    tester,
  ) async {
    await tester.pumpWidget(
      tarjeteDe(
        ConsultaClinica(
          id: 'cons-x',
          pacienteId: 'pac-01',
          medico: 'Médico',
          especialidad: 'Terapia',
          fecha: DateTime(2026, 10, 5, 10),
        ),
      ),
    );

    expect(find.text('Ver detalles'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'El colapsable expandido muestra los 4 ítems cuando todos tienen texto',
    (tester) async {
      await tester.pumpWidget(tarjeteDe(consultaLlena()));

      await tester.tap(find.text('Ver detalles'));
      await tester.pumpAndSettle();

      expect(find.text('MOTIVO DE LA CONSULTA'), findsOneWidget);
      expect(find.text('DIAGNÓSTICO'), findsOneWidget);
      expect(find.text('TRATAMIENTO INDICADO'), findsOneWidget);
      expect(find.text('INSTRUCCIONES DE SEGUIMIENTO'), findsOneWidget);
      expect(
        find.text('Consulta de seguimiento de bienestar general.'),
        findsOneWidget,
      );
      expect(find.text('Evolución favorable.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Con campos parciales solo se presentan los ítems condicionales',
    (tester) async {
      await tester.pumpWidget(tarjeteDe(consultaParcial()));

      await tester.tap(find.text('Ver detalles'));
      await tester.pumpAndSettle();

      expect(find.text('MOTIVO DE LA CONSULTA'), findsOneWidget);
      expect(find.text('DIAGNÓSTICO'), findsOneWidget);
      expect(find.text('TRATAMIENTO INDICADO'), findsNothing);
      expect(find.text('INSTRUCCIONES DE SEGUIMIENTO'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Texto multilínea mantiene los saltos de línea (pre-line)', (
    tester,
  ) async {
    await tester.pumpWidget(
      tarjeteDe(
        ConsultaClinica(
          id: 'cons-ml',
          pacienteId: 'pac-01',
          medico: 'Médico',
          especialidad: 'Terapia',
          fecha: DateTime(2026, 10, 5, 10),
          instrucciones: 'Línea una.\nLínea dos.',
        ),
      ),
    );

    await tester.tap(find.text('Ver detalles'));
    await tester.pumpAndSettle();

    expect(find.text('Línea una.\nLínea dos.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('La tarjeta no se desborda a 320px (ni abierta)', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(tarjeteDe(consultaLlena()));

    await tester.tap(find.text('Ver detalles'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  group('iconoPorEspecialidad (mapeo del mockup, F1)', () {
    test('oftalm → ojo (visibility)', () {
      expect(iconoPorEspecialidad('Oftalmología'), Icons.visibility);
    });
    test('psico y psiqui → corazón-diálogo (volunteer_activism)', () {
      expect(iconoPorEspecialidad('Psicología'), Icons.volunteer_activism);
      expect(iconoPorEspecialidad('Psiquiatría'), Icons.volunteer_activism);
    });
    test('pediat → globo-corazón (child_care)', () {
      expect(iconoPorEspecialidad('Pediatría'), Icons.child_care);
    });
    test('uro → monitor_heart', () {
      expect(iconoPorEspecialidad('Urología'), Icons.monitor_heart);
    });
    test('cardio → corazón (favorite)', () {
      expect(iconoPorEspecialidad('Cardiología'), Icons.favorite);
    });
    test('default → clipboard', () {
      expect(iconoPorEspecialidad('Terapia'), Icons.assignment);
      expect(iconoPorEspecialidad('Cosmetología'), Icons.assignment);
      expect(iconoPorEspecialidad(''), Icons.assignment);
    });
    test('la comparación no distingue mayúsculas', () {
      expect(iconoPorEspecialidad('oftalmología clínica'), Icons.visibility);
      expect(iconoPorEspecialidad('CARDIOLOGÍA'), Icons.favorite);
    });
    test('psico tiene prioridad sobre pediat (orden del script.js)', () {
      // El orden de includes del mock define prioridad: psico antes
      // que pediat en "Psicología pediátrica".
      expect(
        iconoPorEspecialidad('Psicología pediátrica'),
        Icons.volunteer_activism,
      );
    });
  });

  testWidgets('Insignia "Realizada" es reutilizable y muestra el verde', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: Center(child: insigniaRealizada(AppTheme.claro.colorScheme)),
        ),
      ),
    );

    expect(find.text('Realizada'), findsOneWidget);
    // Fondo del token de éxito (no hardcodeado en la vista).
    final contenedor = tester.widget<Container>(
      find.widgetWithText(Container, 'Realizada'),
    );
    expect(
      (contenedor.decoration as BoxDecoration).color,
      AppTheme.claro.colorScheme.tertiaryContainer,
    );
    expect(tester.takeException(), isNull);
  });

  // — PLAN MÓVIL 7 · M3 (§5.2/§5.4): traeHora + detalle lazy HTTP —
  group('traeHora: «Fecha y Hora» (demo) vs «Fecha» sin hora (HTTP, §5.2)', () {
    testWidgets(
      'traeHora false → etiqueta «Fecha» y fecha larga SIN «, 10:30 h» '
      '(la sentinel 00:00 NUNCA se muestra)',
      (tester) async {
        await tester.pumpWidget(tarjeteDe(consultaHttpBase()));

        expect(find.text('Fecha'), findsOneWidget);
        expect(find.text('Fecha y hora'), findsNothing);
        expect(find.text('jueves 29 de octubre'), findsOneWidget);
        expect(find.text('jueves 29 de octubre, 10:30 h'), findsNothing);
        expect(find.text('jueves 29 de octubre, 00:00 h'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('detalle lazy HTTP (§5.4): chevron, spinner, mini-banner y vacío', () {
    testWidgets(
      'HTTP base SIN campos: el chevron AÚN se muestra (regla congelada '
      '`traeHora false` — expandir es la única forma de saberlo)',
      (tester) async {
        await tester.pumpWidget(tarjeteDe(consultaHttpBase()));

        expect(find.text('Ver detalles'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'expandir con el detalle EN VUELO: callback al VM + indicador chico '
      'en el tile (sin campos fantasma debajo)',
      (tester) async {
        var expansiones = 0;
        await tester.pumpWidget(
          tarjetaLazy(
            consulta: consultaHttpBase(),
            cargandoDetalle: true,
            onExpandir: () => expansiones++,
          ),
        );

        await tester.tap(find.text('Ver detalles'));
        await tester.pump(
          const Duration(milliseconds: 300),
        ); // spinner en vuelo

        expect(expansiones, 1, reason: 'onExpandir dispara al VM');
        // Indicador chico DENTRO del tile.
        expect(find.byType(LinearProgressIndicator), findsOneWidget);
        // Sin ítems ni banner mientras carga (solo el indicador).
        expect(find.text('MOTIVO DE LA CONSULTA'), findsNothing);
        expect(find.byIcon(Icons.error_outline), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'detalle FALLADO (errorDetalle): mini-banner peligro + «Reintentar» '
      'dispara el callback del tile (aislado por tarjeta)',
      (tester) async {
        var reintentos = 0;
        await tester.pumpWidget(
          tarjetaLazy(
            consulta: consultaHttpBase(),
            errorDetalle: 'La consulta no existe o no es de tu titularidad.',
            onReintentarDetalle: () {
              reintentos += 1;
            },
          ),
        );

        await tester.tap(find.text('Ver detalles'));
        await tester.pumpAndSettle();

        expect(
          find.text('La consulta no existe o no es de tu titularidad.'),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.error_outline), findsOneWidget);
        expect(find.text('Reintentar'), findsOneWidget);
        expect(find.text('MOTIVO DE LA CONSULTA'), findsNothing);

        await tester.tap(find.text('Reintentar'));
        await tester.pumpAndSettle();
        expect(reintentos, 1);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'detallado enriquecido (campos completos): al expandir muestra los '
      'ítems del RF-13 (mismos labels del demo)',
      (tester) async {
        await tester.pumpWidget(tarjeteDe(consultaHttpEnriquecida()));

        await tester.tap(find.text('Ver detalles'));
        await tester.pumpAndSettle();

        expect(find.text('MOTIVO DE LA CONSULTA'), findsOneWidget);
        expect(find.text('DIAGNÓSTICO'), findsOneWidget);
        expect(find.text('TRATAMIENTO INDICADO'), findsOneWidget);
        expect(find.text('INSTRUCCIONES DE SEGUIMIENTO'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'enriquecida SIN campos (detalle vacío del backend): expandir muestra '
      'la caja mini «Sin detalles clínicos registrados.»',
      (tester) async {
        await tester.pumpWidget(tarjeteDe(consultaHttpVacia()));

        await tester.tap(find.text('Ver detalles'));
        await tester.pumpAndSettle();

        expect(find.text('Sin detalles clínicos registrados.'), findsOneWidget);
        expect(find.text('MOTIVO DE LA CONSULTA'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'la tarjeta HTTP no se desborda a 320px ni con el spinner ni con el '
      'mini-banner del tile',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          tarjetaLazy(consulta: consultaHttpBase(), cargandoDetalle: true),
        );
        await tester.tap(find.text('Ver detalles'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);

        // Mismo tile con el error: también cabe.
        await tester.pumpWidget(
          tarjetaLazy(
            consulta: consultaHttpBase(),
            errorDetalle: 'Sesión expirada. Ingresá de nuevo.',
            onReintentarDetalle: () {},
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ocultar detalles'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ver detalles'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });

  // — Fix visual oscuro: etiquetas/valores de Fecha y Médico legibles —
  // Sin `estiloConPaleta` los tokens crudos (textoSecundario 0xFF607797 y
  // texto 0xFF19314F, los de MODO CLARO) quedaban ilegibles sobre la
  // superficie oscura. Con el remapeo: etiquetas = gris claro secundario
  // de la paleta oscura y valores = texto principal del modo oscuro.
  Color? colorEfectivo(WidgetTester tester, Finder finder) {
    final widget = tester.widget<Text>(finder);
    return widget.style?.color ??
        DefaultTextStyle.of(tester.element(finder)).style.color;
  }

  double contraste(Color a, Color b) {
    double luminancia(Color c) {
      double canal(double v) =>
          v <= 0.03928
          ? v / 12.92
          : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
      return 0.2126 * canal(c.r) +
          0.7152 * canal(c.g) +
          0.0722 * canal(c.b);
    }

    final l1 = luminancia(a);
    final l2 = luminancia(b);
    return (l1 > l2 ? l1 + 0.05 : l2 + 0.05) /
        (l1 > l2 ? l2 + 0.05 : l1 + 0.05);
  }

  testWidgets('modo oscuro: los VALORES de fecha y médico usan el texto '
      'principal de la paleta oscura (legibles)', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.temaInicio(oscuro: true),
        home: Scaffold(
          body: SingleChildScrollView(
            child: TarjetaConsultaHistoria(consulta: consultaLlena()),
          ),
        ),
      ),
    );
    for (final finder in [
      find.text('jueves 29 de octubre, 10:30 h').first,
      find.text('Dr. Orlando Fernández').first,
    ]) {
      final color = colorEfectivo(tester, finder);
      expect(color, PaletaInicio.oscura.texto);
      expect(
        contraste(color!, PaletaInicio.oscura.superficie),
        greaterThanOrEqualTo(4.5),
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('modo oscuro: las ETIQUETAS «Fecha y hora»/«Médico» usan el '
      'gris claro secundario de la paleta oscura', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.temaInicio(oscuro: true),
        home: Scaffold(
          body: SingleChildScrollView(
            child: TarjetaConsultaHistoria(consulta: consultaLlena()),
          ),
        ),
      ),
    );
    for (final finder in [
      find.text('Fecha y hora').first,
      find.text('Médico').first,
    ]) {
      final color = colorEfectivo(tester, finder);
      expect(color, PaletaInicio.oscura.textoSecundario);
      expect(
        contraste(color!, PaletaInicio.oscura.superficie),
        greaterThanOrEqualTo(4.5),
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('modo claro: los tokens quedan SIN remapeo (no-op, sin regresión)',
      (tester) async {
    await tester.pumpWidget(tarjeteDe(consultaLlena()));
    expect(
      colorEfectivo(tester, find.text('jueves 29 de octubre, 10:30 h').first),
      AppTheme.texto,
    );
    expect(
      colorEfectivo(tester, find.text('Fecha y hora').first),
      AppTheme.textoSecundario,
    );
  });
}
