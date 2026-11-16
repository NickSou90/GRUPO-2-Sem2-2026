import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/resumen_medico_repo.dart';
import 'package:medisync/data/repositories/turno_repo_http.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/token_provider.dart';

ApiClient _api(MockClient cliente) => ApiClient(
  tokenProvider: const TokenProviderFijo('token'),
  cliente: cliente,
  baseUrl: 'http://api.test',
);

Map<String, Object?> _turno(int id, String dia, String estado, int reservas) =>
    {
      'id': id,
      'diaSemana': dia,
      'horaInicio': '09:00:00',
      'horaFin': '12:00:00',
      'medicoId': 17,
      'especialidadId': 4,
      'consultorioId': 2,
      'capacidadMaxima': 6,
      'estado': estado,
      'cantidadReservas': reservas,
    };

void main() {
  test(
    'Cuenta los turnos del médico por estado, los de hoy y sus reservas',
    () async {
      final turnos = [
        _turno(1, 'LUNES', 'HABILITADO', 3),
        _turno(2, 'LUNES', 'HABILITADO', 2),
        _turno(3, 'MARTES', 'HABILITADO', 0),
        // Suspendido un lunes: cuenta como asignado pero no como «de hoy».
        _turno(4, 'LUNES', 'SUSPENDIDO_TEMPORAL', 1),
      ];
      final resumen = await ResumenMedicoRepositoryHttp(
        TurnoRepoHttp(
          _api(
            MockClient((pedido) async {
              expect(pedido.url.path, '/api/turnos/mios');
              return http.Response(
                jsonEncode({
                  'contenido': turnos,
                  'pagina': 0,
                  'totalElementos': turnos.length,
                }),
                200,
                headers: {'content-type': 'application/json'},
              );
            }),
          ),
        ),
        // 16/11/2026 es lunes.
        hoy: () => DateTime(2026, 11, 16),
      ).obtener();

      expect(resumen.turnosAsignados, 4);
      expect(resumen.turnosHabilitados, 3);
      expect(resumen.turnosHoy, 2);
      expect(resumen.reservasActivas, 6);
    },
  );

  test('Si falla el backend, los totales quedan en null', () async {
    final resumen = await ResumenMedicoRepositoryHttp(
      TurnoRepoHttp(_api(MockClient((_) async => http.Response('error', 500)))),
    ).obtener();

    expect(resumen.turnosAsignados, isNull);
    expect(resumen.turnosHabilitados, isNull);
    expect(resumen.turnosHoy, isNull);
    expect(resumen.reservasActivas, isNull);
  });
}
