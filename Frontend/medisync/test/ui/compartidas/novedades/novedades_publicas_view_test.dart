import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/anuncio_repo.dart';
import 'package:medisync/domain/models/anuncio.dart';
import 'package:medisync/ui/compartidas/componentes/navbar_publica.dart';
import 'package:medisync/ui/compartidas/novedades/lista_novedades.dart';
import 'package:medisync/ui/compartidas/novedades/novedades_publicas_view.dart';
import 'package:medisync/ui/compartidas/novedades/novedades_view_model.dart';
import 'package:medisync/ui/estilos/app_theme.dart';

/// Repo que solo lista novedades fijas (sin imágenes: nada toca la red).
class _RepoFijo implements AnuncioRepository {
  _RepoFijo(this._anuncios);

  final List<Anuncio> _anuncios;

  @override
  Future<List<Anuncio>> listar() async => _anuncios;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  for (final ancho in [320.0, 1280.0, 2560.0]) {
    testWidgets('Novedades públicas: barra del inicio y listado en $ancho', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(ancho, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final modelo = NovedadesViewModel(
        repositorio: _RepoFijo([
          Anuncio(
            id: 1,
            titulo: '2daPrueba',
            texto: 'Primera imagen cargada al sistema.',
            fechaPublicacion: DateTime(2026, 11, 2),
          ),
        ]),
      );
      addTearDown(modelo.dispose);
      SeccionPublica? destino;
      var contacto = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: NovedadesPublicasView(
            modelo: modelo,
            onSeleccionar: (seccion) => destino = seccion,
            onContacto: () => contacto = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Misma barra que el inicio, con «Novedades» marcada.
      final barra = tester.widget<NavbarPublica>(find.byType(NavbarPublica));
      expect(barra.seccionActual, SeccionPublica.novedades);
      expect(find.byKey(const ValueKey('medisync-logo')), findsOneWidget);

      // Contenido de la captura: título, bajada y novedades completas.
      expect(find.text('Noticias de la institución.'), findsOneWidget);
      expect(find.byType(ListaNovedades), findsOneWidget);
      expect(find.text('2daPrueba'), findsOneWidget);
      expect(find.text('02/11/2026'), findsOneWidget);
      expect(find.text('Primera imagen cargada al sistema.'), findsOneWidget);

      // «Inicio» vuelve al inicio (lo resuelve el router).
      final menu = find.byTooltip('Abrir navegación');
      if (menu.evaluate().isNotEmpty) {
        await tester.tap(menu);
        await tester.pumpAndSettle();
        await tester.tap(
          find.widgetWithText(CheckedPopupMenuItem<Object>, 'Inicio'),
        );
      } else {
        await tester.tap(find.text('Inicio'));
      }
      await tester.pumpAndSettle();
      expect(destino, SeccionPublica.inicio);

      await tester.tap(find.text('Contacto'));
      await tester.pumpAndSettle();
      expect(contacto, isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
