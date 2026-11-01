// Tests de la fábrica única `crearReservaRepo` (CU 2.2 fase lógica —
// plan §4.3 / §M4). Con `flutter test` el `--dart-define=MEDISYNC_DEMO` NO
// viaja, así que la pantalla del define equivale a `demo: false` (HTTP); los
// dos modos se cubren a/b por parámetro. Construcción de `ReservaRepoHttp`:
// solo compone `ApiClient` (sin llamadas al construir — la red queda en el
// primer uso).
import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/data/repositories/crear_reserva_repo.dart';
import 'package:medisync/data/repositories/reserva_repo_http.dart';
import 'package:medisync/data/repositories/reserva_repo_mock.dart';

void main() {
  group('crearReservaRepo · el punto de swap (§4.3)', () {
    test('demo: true → ReservaRepoMock (flujo demo sin backend)', () {
      expect(crearReservaRepo(demo: true), isA<ReservaRepoMock>());
    });

    test('demo: false → ReservaRepoHttp (backend real por ApiClient)', () {
      expect(crearReservaRepo(demo: false), isA<ReservaRepoHttp>());
    });

    test('sin argumento queda en el default del define '
        '(const bool.fromEnvironment(\'MEDISYNC_DEMO\') — false en tests): '
        'HTTP', () {
      // La fábrica usa el define como default; en esta suite no se pasa el
      // define, así que el default es la vía HTTP (dice el plan: default =
      // fuente real; el define solo ACTIVA el mock para demo).
      expect(crearReservaRepo(), isA<ReservaRepoHttp>());
    });
  });
}
