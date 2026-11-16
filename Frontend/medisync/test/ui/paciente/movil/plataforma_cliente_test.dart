import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/ui/paciente/movil/plataforma_cliente.dart';

void main() {
  test('esClienteMovil es true fuera de la web (host de test Flutter)', () {
    // En el entorno de tests Flutter por defecto (host), kIsWeb es false,
    // por lo que esClienteMovil = !kIsWeb debe ser true.
    expect(esClienteMovil, isTrue);
  });

  test('esClienteMovil mantiene el contrato !kIsWeb', () {
    // El contrato del punto único de detección: negación de kIsWeb.
    // (Los tests no están en lib/, así que usar kIsWeb acá está permitido.)
    expect(esClienteMovil, equals(!kIsWeb));
  });
}
