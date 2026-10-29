import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/csv_import_repo.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/token_provider.dart';

void main() {
  test(
    'envía el CSV al endpoint de pacientes y decodifica el reporte',
    () async {
      late http.Request solicitud;
      final api = ApiClient(
        tokenProvider: const TokenProviderFijo('jwt-de-prueba'),
        baseUrl: 'http://backend.local',
        cliente: MockClient((request) async {
          solicitud = request;
          return http.Response(
            jsonEncode({
              'totalFilas': 3,
              'filasDadasDeAlta': 2,
              'rechazos': [
                {'numeroFila': 3, 'motivo': 'Cédula duplicada.'},
              ],
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      final repositorio = CsvImportRepositoryHttp(api);

      final reporte = await repositorio.importar(
        tipo: TipoImportacionCsv.paciente,
        nombreArchivo: 'pacientes.csv',
        bytes: Uint8List.fromList(utf8.encode('cedula,nombre\\n99100101,Ana')),
      );

      expect(solicitud.method, 'POST');
      expect(solicitud.url.path, '/api/altaMasiva/paciente');
      expect(solicitud.headers['Authorization'], 'Bearer jwt-de-prueba');
      expect(
        solicitud.headers['content-type'],
        startsWith('multipart/form-data;'),
      );
      expect(
        solicitud.body,
        contains('name="archivo"; filename="pacientes.csv"'),
      );
      expect(solicitud.body, contains('99100101,Ana'));
      expect(reporte.totalFilas, 3);
      expect(reporte.filasDadasDeAlta, 2);
      expect(reporte.rechazos.single.numeroFila, 3);
      expect(reporte.rechazos.single.motivo, 'Cédula duplicada.');
    },
  );
}
