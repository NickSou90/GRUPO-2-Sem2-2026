import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/domain/busqueda_texto.dart';

void main() {
  group('normalizarBusqueda', () {
    test('pasa a minúsculas, saca tildes y colapsa espacios', () {
      expect(normalizarBusqueda('  Martín   VÉLEZ '), 'martin velez');
      expect(normalizarBusqueda('Núñez Güemes'), 'nunez guemes');
    });
  });

  group('contieneBusqueda', () {
    for (final busqueda in ['velez', 'Velez', 'vélez', 'Vélez', 'VÉLEZ']) {
      test('"$busqueda" encuentra Vélez, velez y VELEZ', () {
        expect(contieneBusqueda('Vélez', busqueda), isTrue);
        expect(contieneBusqueda('velez', busqueda), isTrue);
        expect(contieneBusqueda('Ana VELEZ', busqueda), isTrue);
      });
    }

    test('la ñ cuenta como n', () {
      expect(contieneBusqueda('Núñez', 'nunez'), isTrue);
      expect(contieneBusqueda('Nunez', 'NÚÑEZ'), isTrue);
    });

    test('una búsqueda vacía coincide con todo', () {
      expect(contieneBusqueda('Traumatología', '   '), isTrue);
    });

    test('no coincide si el texto es otro', () {
      expect(contieneBusqueda('Pérez', 'velez'), isFalse);
    });
  });

  test('compararSinTildes ordena Álvarez antes que Bentancor', () {
    final apellidos = ['Bentancor', 'Álvarez', 'alonso']
      ..sort(compararSinTildes);
    expect(apellidos, ['alonso', 'Álvarez', 'Bentancor']);
  });
}
