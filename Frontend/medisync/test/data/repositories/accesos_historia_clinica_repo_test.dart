import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/accesos_historia_clinica_repo.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/sesion_actual.dart';
import 'package:medisync/data/services/token_provider.dart';
import 'package:medisync/domain/models/acceso_historia_clinica.dart';
import 'package:medisync/domain/models/catalogos.dart';

AccesosHistoriaClinicaRepositoryHttp repoCon(http.Client cliente) =>
    AccesosHistoriaClinicaRepositoryHttp(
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

const accesoJson = {
  'id': 31,
  'fecha': '2026-12-04T10:15:02.123-03:00',
  'usuarioId': 731,
  'usuarioNombre': 'Marta Suárez',
  'perfil': 'MEDICO',
  'pacienteId': 42,
  'pacienteNombre': 'Ana Pérez',
  'pacienteCi': '10000004',
  'recurso': 'CONSULTA',
  'consultaId': 7,
  'permitido': false,
};

void main() {
  test(
    'GET /api/historia-clinica/accesos con los filtros y parsea el acceso',
    () async {
      late Uri pedida;
      final repo = repoCon(
        MockClient((peticion) async {
          pedida = peticion.url;
          return respuesta(200, {
            'contenido': [accesoJson],
            'pagina': 1,
            'tamano': 20,
            'totalElementos': 21,
          });
        }),
      );

      final pagina = await repo.listar(
        FiltroAccesosHistoriaClinica(
          cedula: ' 10000004 ',
          permitido: false,
          desde: DateTime(2026, 12, 1),
          hasta: DateTime(2026, 12, 4),
        ),
        pagina: 1,
      );

      expect(pedida.path, '/api/historia-clinica/accesos');
      expect(pedida.queryParameters, {
        'pacienteCi': '10000004',
        'permitido': 'false',
        'desde': '2026-12-01',
        'hasta': '2026-12-04',
        'pagina': '1',
        'tamano': '20',
      });
      expect(pagina.total, 21);
      final acceso = pagina.accesos.single;
      expect(acceso.id, 31);
      expect(
        acceso.fecha,
        DateTime.parse('2026-12-04T13:15:02.123Z').toLocal(),
      );
      expect(acceso.lector, 'Marta Suárez');
      expect(acceso.perfil, Perfil.medico);
      expect(acceso.pacienteNombre, 'Ana Pérez');
      expect(acceso.pacienteCi, '10000004');
      expect(acceso.recurso, RecursoHistoriaClinica.consulta);
      expect(acceso.descripcionRecurso, 'Consulta n.º 7');
      expect(acceso.permitido, isFalse);
    },
  );

  test('sin filtros solo manda la página', () async {
    late Uri pedida;
    final repo = repoCon(
      MockClient((peticion) async {
        pedida = peticion.url;
        return respuesta(200, {'contenido': [], 'totalElementos': 0});
      }),
    );

    await repo.listar(const FiltroAccesosHistoriaClinica());

    expect(pedida.queryParameters, {'pagina': '0', 'tamano': '20'});
  });

  test(
    'el paciente pide /mia/accesos; un usuario borrado se identifica por id',
    () async {
      late Uri pedida;
      final repo = repoCon(
        MockClient((peticion) async {
          pedida = peticion.url;
          return respuesta(200, {
            'contenido': [
              {
                ...accesoJson,
                'usuarioNombre': null,
                'recurso': 'HISTORIA',
                'consultaId': null,
                'permitido': true,
              },
            ],
            'totalElementos': 1,
          });
        }),
      );

      final acceso = (await repo.listarMios(pagina: 2)).accesos.single;

      expect(pedida.path, '/api/historia-clinica/mia/accesos');
      expect(pedida.queryParameters, {'pagina': '2', 'tamano': '20'});
      expect(acceso.lector, 'Usuario eliminado (id 731)');
      expect(acceso.descripcionRecurso, 'Historia clínica');
    },
  );

  test('una respuesta inválida es FormatException', () async {
    final repo = repoCon(
      MockClient(
        (_) async => respuesta(200, {
          'contenido': [
            {...accesoJson, 'recurso': 'OTRA_COSA'},
          ],
          'totalElementos': 1,
        }),
      ),
    );

    expect(
      () => repo.listar(const FiltroAccesosHistoriaClinica()),
      throwsFormatException,
    );
  });

  test('sin sesión real o en demo no hay repositorio del paciente', () {
    expect(crearAccesosHistoriaClinicaRepository(null), isNull);
    expect(crearAccesosHistoriaClinicaRepository(SesionActual()), isNull);
  });
}
