// Tests del CONTRATO de la interfaz `AlmacenLocal` (plan-movil-7 M1) contra
// el fake en memoria — aislados del plugin: el impl real
// (`AlmacenLocalSharedPreferences`) se humea con device/web en M4 (intentar
// mockear el plugin acá no valdría: testearía el mock, no el contrato).
//
// Los 5 puntos del contrato que el decorator (`reserva_repo_cache.dart`)
// asume al leer/escribir/borrar el sobre del caché:
//  1. round-trip de escribir+leer,
//  2. `leer` de clave inexistente → null (criterio MISS del caché),
//  3. `escribir` sobrescribe (refresco stale-while-revalidate D4),
//  4. `borrar` elimina y `leer` vuelve a null (cache corrupto → D8),
//  5. `borrar` de clave inexistente NO lanza (el D8 lo llama sin check
//     previo de existencia).
import 'package:flutter_test/flutter_test.dart';

import 'almacen_local_en_memoria.dart';

void main() {
  group('AlmacenLocal · contrato de la interfaz (fake en memoria)', () {
    late AlmacenLocalEnMemoria almacen;

    setUp(() => almacen = AlmacenLocalEnMemoria());

    test('escribir + leer hace round-trip del valor', () async {
      await almacen.escribir('clave', 'sobre-json');

      expect(await almacen.leer('clave'), 'sobre-json');
    });

    test('leer de clave inexistente devuelve null (MISS)', () async {
      expect(await almacen.leer('nunca-escrita'), isNull);
    });

    test('escribir sobrescribe el valor previo de la clave', () async {
      await almacen.escribir('clave', 'v1');
      await almacen.escribir('clave', 'v2');

      expect(await almacen.leer('clave'), 'v2');
    });

    test('borrar elimina la clave: leer vuelve a null', () async {
      await almacen.escribir('clave', 'sobre');
      await almacen.borrar('clave');

      expect(await almacen.leer('clave'), isNull);
    });

    test('borrar una clave inexistente no lanza', () async {
      await expectLater(almacen.borrar('nunca-escrita'), completes);
    });
  });
}
