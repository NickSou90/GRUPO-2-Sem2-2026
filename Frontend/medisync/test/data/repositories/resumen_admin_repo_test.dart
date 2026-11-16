import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/resumen_admin_repo.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/token_provider.dart';

ResumenAdminRepository _repo(MockClient cliente) => ResumenAdminRepositoryHttp(
  ApiClient(
    tokenProvider: const TokenProviderFijo('token'),
    cliente: cliente,
    baseUrl: 'http://api.test',
  ),
);

http.Response _pagina(int total) => http.Response(
  jsonEncode({
    'contenido': [],
    'pagina': 0,
    'tamano': 1,
    'totalElementos': total,
  }),
  200,
  headers: {'content-type': 'application/json'},
);

void main() {
  test('Lee los totales y descuenta los pacientes de los usuarios', () async {
    final pedidos = <Uri>[];
    final resumen = await _repo(
      MockClient((pedido) async {
        pedidos.add(pedido.url);
        final query = pedido.url.queryParameters;
        expect(query['size'], '1');
        return switch (pedido.url.path) {
          '/api/usuarios' when query['perfil'] == 'PACIENTE' => _pagina(1250),
          '/api/usuarios' => _pagina(1268),
          '/api/consultorios' => _pagina(12),
          '/api/especialidades' => _pagina(25),
          _ => http.Response('', 404),
        };
      }),
    ).obtener();

    expect(pedidos, hasLength(4));
    expect(resumen.pacientes, 1250);
    expect(resumen.consultorios, 12);
    expect(resumen.especialidades, 25);
    expect(resumen.usuarios, 18);
  });

  test('Un total que falla queda en null sin afectar a los demás', () async {
    final resumen = await _repo(
      MockClient((pedido) async {
        if (pedido.url.path == '/api/consultorios') {
          return http.Response('error', 500);
        }
        return _pagina(3);
      }),
    ).obtener();

    expect(resumen.consultorios, isNull);
    expect(resumen.especialidades, 3);
    expect(resumen.pacientes, 3);
    expect(resumen.usuarios, 0);
  });
}
