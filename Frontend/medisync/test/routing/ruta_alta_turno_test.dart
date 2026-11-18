import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/funcionario/componentes/navbar_funcionario.dart';

void main() {
  // Nota: sin el backend corriendo, la carga de catálogos termina en
  // ErrorConexion (aviso + «Reintentar»): el test de ruta solo verifica el
  // registro de la ruta y su render base, no los datos del formulario.
  testWidgets('La ruta /funcionario/alta-turno abre «Alta de turno»',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1920, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    // Ancho suficiente para que la navegación del funcionario se vea
    // extendida (sin menú hamburguesa) con la fuente de prueba.
    await tester.binding.setSurfaceSize(const Size(2600, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final router = crearAppRouter(
      ubicacionInicial: RutaApp.funcionarioAltaTurno.path,
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(
      find.text('Registre un horario de atención que se repetirá cada semana.'),
      findsOneWidget,
    );
    expect(find.byType(NavbarFuncionario), findsOneWidget);
    expect(
      router.routeInformationProvider.value.uri.path,
      RutaApp.funcionarioAltaTurno.path,
    );

    // Desde la pantalla de alta, la barra vuelve al inicio del rol.
    final textoOpcion = find.descendant(
      of: find.byType(NavbarFuncionario),
      matching: find.text('Inicio'),
    );
    await tester.tap(textoOpcion);
    await tester.pumpAndSettle();
    expect(
      router.routeInformationProvider.value.uri.path,
      RutaApp.funcionario.path,
    );
    expect(router.routeInformationProvider.value.uri.path,
        isNot(RutaApp.funcionarioAltaTurno.path));
  });
}
