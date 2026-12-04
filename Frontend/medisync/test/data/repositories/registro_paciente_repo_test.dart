import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/registro_paciente_repo.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/token_provider.dart';

void main() {
  test(
    'registra paciente en backend sin token y decodifica confirmación',
    () async {
      late http.Request solicitud;
      final api = ApiClient(
        tokenProvider: const TokenProviderFijo('no-se-debe-enviar'),
        baseUrl: 'http://backend.local',
        cliente: MockClient((request) async {
          solicitud = request;
          return http.Response(
            jsonEncode({
              'usuarioId': 12,
              'nombre': 'María',
              'apellido': 'Rodríguez',
              'email': 'maria@correo.uy',
            }),
            201,
            headers: {'content-type': 'application/json'},
          );
        }),
      );

      final mensaje = await RegistroPacienteRepositoryHttp(api).registrar(
        cedula: '48765432',
        email: 'maria@correo.uy',
        password: 'clave-segura',
      );

      expect(solicitud.method, 'POST');
      expect(solicitud.url.path, '/api/pacientes/registro');
      expect(solicitud.headers.containsKey('authorization'), isFalse);
      expect(jsonDecode(solicitud.body), {
        'ci': '48765432',
        'email': 'maria@correo.uy',
        'password': 'clave-segura',
        'aceptaPrivacidad': true,
      });
      expect(
        mensaje,
        'Registro completado para María Rodríguez (maria@correo.uy).',
      );
    },
  );
}
