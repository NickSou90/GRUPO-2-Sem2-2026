import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/l10n/errores_backend.dart';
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
  testWidgets('en español se muestra el detail del backend tal cual', (
    tester,
  ) async {
    await montarEn(tester, const Locale('es'));
    expect(traducirErrorBackend('TURNO_SIN_CUPOS', null), isNull);
    expect(
      const ErrorConexion().mensajeDeBackend,
      'No se pudo conectar con el servidor.',
    );
  });

  testWidgets('en inglés se traduce por código', (tester) async {
    await montarEn(tester, const Locale('en'));
    expect(
      traducirErrorBackend('TURNO_SIN_CUPOS', null),
      'The shift has no openings for that date.',
    );
    expect(
      traducirErrorBackend('ANUNCIO_INEXISTENTE', {'id': '12'}),
      "Announcement 12 doesn't exist.",
    );
    expect(traducirErrorBackend('CODIGO_NUEVO', null), isNull);
    expect(traducirErrorBackend(null, null), isNull);
    expect(
      const ErrorConexion().mensajeDeBackend,
      "Couldn't connect to the server.",
    );
    expect(
      const ErrorConflicto('Texto del backend').mensajeDeBackend,
      'Texto del backend',
    );
  });
}
