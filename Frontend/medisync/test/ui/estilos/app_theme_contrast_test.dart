import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/ui/componentes/etiqueta_campo_requerida.dart';
import 'package:medisync/ui/estilos/app_theme.dart';

void main() {
  testWidgets('adapta los estilos de texto a la paleta oscura', (tester) async {
    late TextStyle texto;
    late TextStyle textoSecundario;
    late TextStyle primario;
    late TextStyle acento;
    late TextStyle pestana;
    late Color botonSecundario;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.temaInicio(oscuro: true),
        home: Scaffold(
          body: Builder(
            builder: (context) {
              texto = AppTheme.estiloConPaleta(
                context,
                AppTheme.textoDetalleClinicoValor,
              );
              textoSecundario = AppTheme.estiloConPaleta(
                context,
                AppTheme.textoEstadoVacioMovil,
              );
              primario = AppTheme.estiloConPaleta(
                context,
                AppTheme.textoInsigniaContador,
              );
              acento = AppTheme.estiloConPaleta(
                context,
                AppTheme.etiquetaUltimoRegistro,
              );
              pestana = AppTheme.estiloConPaleta(
                context,
                AppTheme.textoPestanaActiva,
              );
              botonSecundario = AppTheme.colorConPaleta(
                context,
                AppTheme.textoBotonSecundario,
              );
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );

    expect(texto.color, PaletaInicio.oscura.texto);
    expect(
      _contraste(texto.color!, PaletaInicio.oscura.superficie),
      greaterThanOrEqualTo(4.5),
    );
    expect(textoSecundario.color, PaletaInicio.oscura.textoSecundario);
    expect(
      _contraste(textoSecundario.color!, PaletaInicio.oscura.superficie),
      greaterThanOrEqualTo(4.5),
    );
    expect(primario.color, PaletaInicio.oscura.primario);
    expect(
      _contraste(primario.color!, PaletaInicio.oscura.primarioSuave),
      greaterThanOrEqualTo(4.5),
    );
    expect(acento.color, PaletaInicio.oscura.acentoPublicoBrillante);
    expect(
      _contraste(acento.color!, PaletaInicio.oscura.acentoPublicoSuave),
      greaterThanOrEqualTo(4.5),
    );
    expect(pestana.color, PaletaInicio.oscura.primario);
    expect(botonSecundario, PaletaInicio.oscura.texto);
    expect(
      _contraste(botonSecundario, PaletaInicio.oscura.superficie),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets('mantiene los colores originales en el tema claro', (
    tester,
  ) async {
    late TextStyle acento;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: Builder(
            builder: (context) {
              acento = AppTheme.estiloConPaleta(
                context,
                AppTheme.etiquetaUltimoRegistro,
              );
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );

    expect(acento.color, AppTheme.verdeAzuladoModuloAdmin);
  });

  testWidgets('etiqueta requerida conserva contraste en tema oscuro', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.temaInicio(oscuro: true),
        home: const Scaffold(body: EtiquetaCampoRequerida(texto: 'Nombre')),
      ),
    );

    final span = tester.widget<Text>(find.byType(Text)).textSpan! as TextSpan;
    final colorEtiqueta = span.style!.color!;
    final colorRequerido = (span.children!.single as TextSpan).style!.color!;

    expect(colorEtiqueta, PaletaInicio.oscura.texto);
    expect(
      _contraste(colorEtiqueta, PaletaInicio.oscura.superficie),
      greaterThanOrEqualTo(4.5),
    );
    expect(colorRequerido, AppTheme.temaInicio(oscuro: true).colorScheme.error);
    expect(
      _contraste(colorRequerido, PaletaInicio.oscura.superficie),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets('adapta estilos y colores semánticos de auditoría', (
    tester,
  ) async {
    late TextStyle accion;
    late Color colorExito;
    late Color colorError;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.temaInicio(oscuro: true),
        home: Scaffold(
          body: Builder(
            builder: (context) {
              accion = AppTheme.estiloConPaleta(
                context,
                AppTheme.textoAccionAuditoria,
              );
              colorExito = AppTheme.colorConPaleta(context, AppTheme.exito);
              colorError = AppTheme.colorConPaleta(context, AppTheme.peligro);
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );

    final temaOscuro = AppTheme.temaInicio(oscuro: true);
    expect(accion.color, PaletaInicio.oscura.texto);
    expect(colorExito, temaOscuro.colorScheme.tertiary);
    expect(colorError, temaOscuro.colorScheme.error);
    expect(
      _contraste(colorExito, PaletaInicio.oscura.superficie),
      greaterThanOrEqualTo(3),
    );
    expect(
      _contraste(colorError, PaletaInicio.oscura.superficie),
      greaterThanOrEqualTo(3),
    );
  });
}

double _contraste(Color primero, Color segundo) {
  final luminanciaAlta = primero.computeLuminance() > segundo.computeLuminance()
      ? primero.computeLuminance()
      : segundo.computeLuminance();
  final luminanciaBaja = primero.computeLuminance() < segundo.computeLuminance()
      ? primero.computeLuminance()
      : segundo.computeLuminance();
  return (luminanciaAlta + 0.05) / (luminanciaBaja + 0.05);
}
