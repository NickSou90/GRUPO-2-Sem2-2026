import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/paciente_repo.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/token_provider.dart';

void main() {
  test('darAlta envía POST /api/pacientes con los datos y decodifica respuesta', () async {
    late http.Request solicitud;
    final api = ApiClient(
      tokenProvider: const TokenProviderFijo('jwt-de-prueba'),
      baseUrl: 'http://backend.local',
      cliente: MockClient((request) async {
        solicitud = request;
        return http.Response(
          jsonEncode({
            'id': 12,
            'cedula': '48765432',
            'nombre': 'María',
            'apellido': 'Rodríguez',
            'email': 'maria.rodriguez@correo.uy',
          }),
          201,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final paciente = await PacienteRepositoryHttp(api).darAlta(
      cedula: '48765432',
      nombre: 'María',
      apellido: 'Rodríguez',
      email: 'maria.rodriguez@correo.uy',
    );

    expect(solicitud.method, 'POST');
    expect(solicitud.url.path, '/api/pacientes');
    expect(jsonDecode(solicitud.body), {
      'cedula': '48765432',
      'nombre': 'María',
      'apellido': 'Rodríguez',
      'email': 'maria.rodriguez@correo.uy',
    });
    expect(paciente.id, 12);
    expect(paciente.cedula, '48765432');
    expect(paciente.nombre, 'María');
    expect(paciente.apellido, 'Rodríguez');
    expect(paciente.email, 'maria.rodriguez@correo.uy');
  });
}

