// Tests de la fábrica única `crearConsultasRepo` (plan Móvil 7 §2.4/F8 —
// PARALELA a `crear_reserva_repo`). Con `flutter test` el
// `--dart-define=MEDISYNC_DEMO` NO viaja, así que la rama del define
// equivale a `demo: false` (HTTP); los dos modos se cubren a/b por
// parámetro. Construcción de `ConsultasRepoHttp`: solo compone `ApiClient`
// (CERO llamadas al construir — la red queda en el primer uso).
//
// ⚠ El TIPO interno del `TokenProvider` NO es observable: tanto `_api` en
// `ConsultasRepoHttp` como `tokenProvider` en `ApiClient` quedan tras
// campos privados. El caso de sesión se aserta por COMPORTAMIENTO
// observable: con sesión vacía, la primera llamada lanza `ErrorSesion` —
// `TokenProviderSesion.obtenerToken()` devuelve null y el guard de
// `ApiClient` corta ANTES de tocar la red (cero tokens falsos).
import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/data/repositories/consultas_repo_http.dart';
import 'package:medisync/data/repositories/consultas_repo_mock.dart';
import 'package:medisync/data/repositories/crear_consultas_repo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/data/services/sesion_actual.dart';

void main() {
  group('crearConsultasRepo · el punto de swap (plan Móvil 7 §2.4/F8)', () {
    test('demo: true → ConsultasRepoMock (flujo demo sin backend)', () {
      expect(crearConsultasRepo(demo: true), isA<ConsultasRepoMock>());
    });

    test('demo: false → ConsultasRepoHttp (backend real por ApiClient)', () {
      expect(crearConsultasRepo(demo: false), isA<ConsultasRepoHttp>());
    });

    test('sin argumento queda en el default del define '
        '(const bool.fromEnvironment(\'MEDISYNC_DEMO\') — false en tests): '
        'HTTP', () {
      // La fábrica usa el define como default; en esta suite no se pasa el
      // define, así que el default es la vía HTTP (default = fuente real;
      // el define solo ACTIVA el mock para demo).
      expect(crearConsultasRepo(), isA<ConsultasRepoHttp>());
    });

    test('demo: true con sesión no presente → ConsultasRepoMock igual '
        '(el demo NO consume sesión)', () {
      expect(
        crearConsultasRepo(sesion: SesionActual(), demo: true),
        isA<ConsultasRepoMock>(),
      );
    });

    test('sin sesion (null) → HTTP que lanza ErrorSesion al primer uso '
        '(TokenProvider sin token: guard ANTES de la red, nada de tokens '
        'falsos)', () async {
      final repo = crearConsultasRepo(demo: false, sesion: null);

      // La lectura RF-12 necesita token → el guard de `ApiClient` lanza
      // `ErrorSesion` antes de abrir socket: la aserción no depende de que
      // haya (o no) backend en localhost:8080.
      expect(
        repo.obtenerConsultasPaciente('pac-01'),
        throwsA(isA<ErrorSesion>()),
      );
    });

    test('con sesion poblada pero vacía en memoria → ErrorSesion igual '
        '(el JWT llega cuando CU 1.1 guarda la sesión)', () async {
      final repo = crearConsultasRepo(demo: false, sesion: SesionActual());

      expect(
        repo.detalleConsulta('7'),
        throwsA(isA<ErrorSesion>()),
      );
    });

    test('con sesion → HTTP también (la sesión viaja dentro del ApiClient; '
        'el tipo del TokenProvider no es observable desde afuera)', () {
      expect(
        crearConsultasRepo(demo: false, sesion: SesionActual()),
        isA<ConsultasRepoHttp>(),
      );
    });
  });

  group('crearConsultasRepo · el modo demo sirve la SUITE del mock (RF-12 '
      '+ RF-13 instantáneo)', () {
    test('demo → listado del seed desc + detalle por id de la misma fuente',
        () async {
      final repo = crearConsultasRepo(demo: true) as ConsultasRepoMock;

      final consultas = await repo.obtenerConsultasPaciente('pac-01');
      expect(consultas, isNotEmpty);
      expect(consultas.map((c) => c.id), contains('cons-01'));
      // El detalle de un id de la MISMA fuente responde instantáneo (M1).
      final detalle = await repo.detalleConsulta(consultas.first.id);
      expect(detalle.id, consultas.first.id);
    });

    test('sin sesion → el DETALLE de un id demo también corta ANTES de la '
        'red en HTTP (ErrorSesion del guard)', () async {
      final repo = crearConsultasRepo(demo: false, sesion: null);

      expect(
        repo.detalleConsulta('cons-01'),
        throwsA(isA<ErrorSesion>()),
      );
    });
  });
}
