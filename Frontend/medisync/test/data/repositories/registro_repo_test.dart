import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/registro_repo.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/data/services/token_provider.dart';

void main() {
  test('normaliza CI y correo sin modificar la contraseña', () async {
    final cliente = MockClient((peticion) async {
      expect(jsonDecode(peticion.body), {
        'ci': '12345678',
        'email': 'paciente@example.com',
        'password': ' clave-segura ',
      });
      expect(peticion.headers.containsKey('Authorization'), isFalse);
      expect(peticion.url.path, '/api/usuarios/registro-paciente');
      return http.Response(
        jsonEncode({
          'usuarioId': 42,
          'nombre': 'Paciente',
          'apellido': 'Prueba',
          'email': 'paciente@example.com',
        }),
        201,
      );
    });
    addTearDown(cliente.close);
    final repo = RegistroRepo(
      api: ApiClient(
        tokenProvider: const TokenProviderAnonimo(),
        cliente: cliente,
      ),
    );
    await repo.registrar(
      ci: ' 12345678 ',
      correo: ' paciente@example.com ',
      clave: ' clave-segura ',
    );
  });

  for (final cuerpo in [
    '{}',
    '{"usuarioId":null}',
    '{"usuarioId":0}',
    '{"usuarioId":"42"}',
  ]) {
    test('no confirma una cuenta con respuesta inválida: $cuerpo', () async {
      final cliente = MockClient((_) async => http.Response(cuerpo, 201));
      addTearDown(cliente.close);
      final repo = RegistroRepo(
        api: ApiClient(
          tokenProvider: const TokenProviderAnonimo(),
          cliente: cliente,
        ),
      );
      await expectLater(
        repo.registrar(
          ci: '12345678',
          correo: 'paciente@example.com',
          clave: 'clave-segura',
        ),
        throwsA(isA<ErrorServidor>()),
      );
    });
  }
}
