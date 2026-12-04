import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/domain/models/turno.dart';
import 'package:medisync/l10n/fechas.dart';
import 'package:medisync/l10n/idioma_app.dart';

/// Monta una app en [idioma] para que [textosActuales] quede en ese idioma.
Future<void> montarEn(WidgetTester tester, Locale idioma) async {
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: idioma,
      home: const IdiomaActual(child: SizedBox.shrink()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  // Miércoles 5 de noviembre de 2025.
  final fecha = DateTime(2025, 11, 5);

  testWidgets('en español', (tester) async {
    await montarEn(tester, const Locale('es'));
    expect(nombreDia(fecha), 'Miércoles');
    expect(mesYAnio(fecha), 'Noviembre 2025');
    expect(fechaDiaMes(fecha), '5 de noviembre');
    expect(fechaLargaTexto(fecha), '5 de noviembre de 2025');
    expect(fechaConDia(fecha), 'Miércoles 5 de noviembre de 2025');
    expect(DiaSemana.SABADO.etiqueta, 'Sábado');
  });

  testWidgets('en inglés', (tester) async {
    await montarEn(tester, const Locale('en'));
    expect(nombreDia(fecha), 'Wednesday');
    expect(mesYAnio(fecha), 'November 2025');
    expect(fechaDiaMes(fecha), 'November 5');
    expect(fechaLargaTexto(fecha), 'November 5, 2025');
    expect(fechaConDia(fecha), 'Wednesday, November 5, 2025');
    expect(DiaSemana.SABADO.etiqueta, 'Saturday');
  });
}
