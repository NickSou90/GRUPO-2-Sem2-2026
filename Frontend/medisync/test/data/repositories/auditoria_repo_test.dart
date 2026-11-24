import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/auditoria_repo.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/data/services/token_provider.dart';
import 'package:medisync/domain/models/catalogos.dart';
import 'package:medisync/domain/models/registro_auditoria.dart';

AuditoriaRepositoryHttp repoCon(http.Client cliente) => AuditoriaRepositoryHttp(
  ApiClient(
    tokenProvider: const TokenProviderFijo('jwt-de-prueba'),
    baseUrl: 'http://backend.local',
    cliente: cliente,
  ),
);

http.Response respuesta(int status, Object cuerpo) => http.Response(
  jsonEncode(cuerpo),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

const registroJson = {
  'id': 9,
  'fechaRegistro': '2026-11-07T16:00:00-03:00',
  'esquema': 'public',
  'tabla': 'reserva_orden',
  'operacion': 'UPDATE',
  'filaId': {'id': 4},
  'tipoActor': 'USUARIO',
  'usuarioId': 12,
  'actorNombre': 'Ana Pérez',
  'procesoSistema': null,
  'datosAnteriores': {'estado': 'RESERVADO'},
  'datosNuevos': {'estado': 'CANCELADO'},
  'actorCedula': '12345678',
  'actorPerfil': 'PACIENTE',
  'actorUrlFoto': 'https://firmada/12',
};

void main() {
  test('GET /api/auditoria con los filtros y la página, y parsea el registro',
      () async {
    late Uri pedida;
    final repo = repoCon(
      MockClient((peticion) async {
        pedida = peticion.url;
        return respuesta(200, {
          'contenido': [registroJson],
          'pagina': 1,
          'tamano': 20,
          'totalElementos': 41,
        });
      }),
    );

    final pagina = await repo.listar(
      FiltroAuditoria(
        usuario: '  pérez ',
        tipo: TipoUsuarioAuditoria.medico,
        desde: DateTime(2026, 11, 1),
        hasta: DateTime(2026, 11, 30),
      ),
      pagina: 1,
    );

    expect(pedida.path, '/api/auditoria');
    expect(pedida.queryParameters, {
      'usuario': 'pérez',
      'perfil': 'MEDICO',
      'desde': '2026-11-01',
      'hasta': '2026-11-30',
      'pagina': '1',
      'tamano': '20',
    });
    expect(pagina.total, 41);
    final registro = pagina.registros.single;
    expect(registro.id, 9);
    expect(registro.operacion, OperacionAuditoria.modificacion);
    expect(registro.idFila, 4);
    expect(registro.esSistema, isFalse);
    expect(registro.actorNombre, 'Ana Pérez');
    expect(registro.actorCedula, '12345678');
    expect(registro.actorPerfil, Perfil.paciente);
    expect(registro.actorUrlFoto, 'https://firmada/12');
    expect(registro.fecha.toUtc(), DateTime.utc(2026, 11, 7, 19));
  });

  test('el tipo «Sistema» se pide como tipoActor=SISTEMA, sin perfil', () {
    expect(
      AuditoriaRepositoryHttp.queryDe(
        const FiltroAuditoria(tipo: TipoUsuarioAuditoria.sistema),
      ),
      {'tipoActor': 'SISTEMA'},
    );
    expect(AuditoriaRepositoryHttp.queryDe(const FiltroAuditoria()), isEmpty);
  });

  test('un 403 propaga como ApiError', () async {
    final repo = repoCon(
      MockClient(
        (_) async => respuesta(403, {
          'title': 'Prohibido',
          'detail': 'No tiene permisos.',
          'status': 403,
        }),
      ),
    );

    expect(
      () => repo.listar(const FiltroAuditoria()),
      throwsA(isA<ApiError>()),
    );
  });

  test('una respuesta sin contenido es inválida', () async {
    final repo = repoCon(MockClient((_) async => respuesta(200, {'x': 1})));

    expect(
      () => repo.listar(const FiltroAuditoria()),
      throwsA(isA<FormatException>()),
    );
  });
}
