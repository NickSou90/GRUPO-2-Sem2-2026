import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/medico/otorgar_pase/otorgar_pase_view.dart';

import '../support/agenda_medica.dart';

void main() {
  for (final path in [
    '/medico/registrar-consulta',
    '/medico/turnos/20/consultas',
    '/medico/turnos/10/consultas/201',
    '/medico/turnos/10/consultas/999',
    '/medico/turnos/invalido/consultas',
  ]) {
    testWidgets('El acceso sin contexto válido vuelve a Mis turnos: $path', (
      tester,
    ) async {
      final router = crearAppRouter(
        ubicacionInicial: path,
        agendaMedica: agendaDePrueba(),
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        RutaApp.medicoTurnos.path,
      );
      expect(find.byType(OtorgarPaseView), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'Una URL de pase exige registrar antes la consulta en el backend',
    (tester) async {
      final router = crearAppRouter(
        ubicacionInicial: '/medico/turnos/10/consultas/101/pase',
        agendaMedica: agendaDePrueba(),
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        '/medico/turnos/10/consultas/101',
      );
      expect(find.byType(OtorgarPaseView), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
