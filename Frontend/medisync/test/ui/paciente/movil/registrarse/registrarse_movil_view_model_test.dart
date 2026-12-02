import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/registro_repo.dart';
import 'package:medisync/data/repositories/registro_repo_mock.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/sesion.dart';
import 'package:medisync/ui/paciente/movil/registrarse/registrarse_movil_view_model.dart';

/// Fake del `RegistroRepo` para los tests del VM: demora configurable y
/// respuesta configurable (Sesion de éxito o ApiError). Sin configurar,
/// lanza fuerte para no disfrazar un caso no cubierto.
class _RegistroRepoFalso implements RegistroRepo {
  _RegistroRepoFalso({this.sesion, this.error});

  int llamadas = 0;
  final Sesion? sesion;
  final ApiError? error;

  @override
  Future<Sesion> registrarPaciente({
    required String cedula,
    required String email,
    required String password,
  }) async {
    llamadas++;
    final error = this.error;
    if (error != null) throw error;
    final sesion = this.sesion;
    if (sesion != null) return sesion;
    throw StateError('El fake no fue configurado para responder.');
  }
}

/// Fake del `RegistroRepo` cuyo `registrarPaciente` queda PENDIENTE en un
/// `Completer` creado por llamada: permite simular una respuesta que llega
/// DESPUÉS de un `dispose()` (B1) o courtar el estado `enviando` (B2).
class _RegistroRepoPendiente implements RegistroRepo {
  final pendientes = <Completer<Sesion>>[];

  @override
  Future<Sesion> registrarPaciente({
    required String cedula,
    required String email,
    required String password,
  }) {
    final completer = Completer<Sesion>();
    pendientes.add(completer);
    return completer.future;
  }
}

/// Sesión éxito de prueba (perfil PACIENTE, como el registro mock).
const _sesionExito = Sesion(
  tokenAcceso: 'token-acceso-prueba',
  tokenRefresco: null,
  usuarioId: 'paciente-39452168',
  correo: 'lucia.fernandez@example.com',
  nombreCompleto: 'lucia.fernandez',
  perfil: Perfil.PACIENTE,
);

void main() {
  group('RegistrarseMovilViewModel', () {
    test('estado inicial inactivo, sin banner ni sesión', () {
      final modelo = RegistrarseMovilViewModel(
        repositorio: _RegistroRepoFalso(),
      );
      modelo.dispose();
      expect(modelo.estado, EstadoRegistrarse.inactivo);
      expect(modelo.banner, isNull);
      expect(modelo.sesion, isNull);
      expect(modelo.enviando, isFalse);
    });

    test('validación preventiva local: cualquier campo vacío → banner del '
        'mock y CERO llamadas al repo', () async {
      final repo = _RegistroRepoFalso(sesion: _sesionExito);
      final modelo = RegistrarseMovilViewModel(repositorio: repo);

      await modelo.registrar(cedula: '', correo: 'x@y.com', contrasenia: '123');
      expect(modelo.banner, 'Por favor, complete todos los campos obligatorios.');
      expect(modelo.estado, EstadoRegistrarse.error);

      await modelo.registrar(
        cedula: '3.945.216-8',
        correo: 'x@y.com',
        contrasenia: '',
      );
      expect(modelo.banner, 'Por favor, complete todos los campos obligatorios.');

      // Máscara ligera: cédula con SOLO puntos/guion/espacios es vacía.
      await modelo.registrar(
        cedula: ' . - - . ',
        correo: 'x@y.com',
        contrasenia: '123',
      );
      expect(modelo.banner, 'Por favor, complete todos los campos obligatorios.');

      // El repo nunca fue consultado.
      expect(repo.llamadas, 0);
      modelo.dispose();
    });

    test('éxito: expone la Sesion del repo en estado exito (sin banner)',
        () async {
      final modelo = RegistrarseMovilViewModel(
        repositorio: _RegistroRepoFalso(sesion: _sesionExito),
      );

      await modelo.registrar(
        cedula: '3.945.216-8',
        correo: 'lucia.fernandez@example.com',
        contrasenia: '123',
      );

      expect(modelo.estado, EstadoRegistrarse.exito);
      expect(modelo.banner, isNull);
      expect(modelo.sesion, same(_sesionExito));
      modelo.dispose();
    });

    test('error del repo: banner con el mensaje EXACTO y estado error',
        () async {
      const mensajeMock =
          'No estás habilitado para registrarte. La cédula y el correo deben '
          'coincidir con el padrón de la institución. Comunícate con la '
          'institución para revisar tus datos.';
      final modelo = RegistrarseMovilViewModel(
        repositorio: _RegistroRepoFalso(
          error: const ErrorDatosInvalidos(mensajeMock, 400),
        ),
      );

      await modelo.registrar(
        cedula: '12765041',
        correo: 'alguien@example.com',
        contrasenia: '123',
      );

      expect(modelo.estado, EstadoRegistrarse.error);
      expect(modelo.banner, mensajeMock);
      expect(modelo.sesion, isNull);
      modelo.dispose();
    });

    test('descartarBanner: escribir después de un error limpia la alerta',
        () async {
      final modelo = RegistrarseMovilViewModel(
        repositorio: _RegistroRepoFalso(
          error: const ErrorDatosInvalidos('Ya existe un registro con esta cédula.', 409),
        ),
      );

      await modelo.registrar(
        cedula: '34515892',
        correo: 'alguien@example.com',
        contrasenia: '123',
      );
      expect(modelo.banner, isNotNull);

      modelo.descartarBanner();
      expect(modelo.banner, isNull);
      expect(modelo.estado, EstadoRegistrarse.inactivo);
      modelo.dispose();
    });

    test('default del repo es el mock demo (punto único de swap)', () {
      final modelo = RegistrarseMovilViewModel();
      modelo.dispose();
      expect(modelo.repositorio, isA<RegistroRepoMock>());
    });

    // B1: si la vista se descarta con el registro en vuelo, el `Future` del
    // repo puede terminar DESPUÉS del `dispose()` — resolverlo no debe
    // crashear con "A ChangeNotifier was used after being disposed".
    test('registrar en vuelo + dispose: resolver no crashea post-dispose (B1)',
        () async {
      final repo = _RegistroRepoPendiente();
      final modelo = RegistrarseMovilViewModel(repositorio: repo);

      // En vuelo: el `registrar()` queda clavado esperando el Completer.
      final enVuelo = modelo.registrar(
        cedula: '3.945.216-8',
        correo: _sesionExito.correo,
        contrasenia: '123',
      );
      expect(modelo.estado, EstadoRegistrarse.enviando);

      modelo.dispose();
      repo.pendientes.single.complete(_sesionExito);
      await enVuelo; // sin excepción: el guard de `_notificar()` la evita
      expect(modelo.estado, EstadoRegistrarse.exito);
    });

    // B1, caso falla: mismo guard cuando el repo responde con error después
    // del dispose.
    test('registrar en vuelo + dispose: resolver con error tampoco crashea',
        () async {
      final repo = _RegistroRepoPendiente();
      final modelo = RegistrarseMovilViewModel(repositorio: repo);

      final enVuelo = modelo.registrar(
        cedula: '3.945.216-8',
        correo: _sesionExito.correo,
        contrasenia: '123',
      );

      modelo.dispose();
      repo.pendientes.single
          .completeError(const ErrorDatosInvalidos('cédula duplicada', 409));
      await enVuelo; // sin excepción post-dispose
      expect(modelo.estado, EstadoRegistrarse.error);
    });

    // B2: si el VM se reusa tras un éxito, una nueva llamada limpia la
    // sesión VIEJA al entrar en `enviando` (la vista solo actúa ante la
    // sesión NUEVA).
    test('registrar() resetea la sesión previa al entrar en enviando (B2)',
        () async {
      final repo = _RegistroRepoPendiente();
      final modelo = RegistrarseMovilViewModel(repositorio: repo);

      // 1er intento: en vuelo → éxito → deja sesion no-null.
      final primera = modelo.registrar(
        cedula: '3.945.216-8',
        correo: _sesionExito.correo,
        contrasenia: '123',
      );
      repo.pendientes.first.complete(_sesionExito);
      await primera;
      expect(modelo.sesion, same(_sesionExito));

      // 2do intento: entra `enviando` → la sesión vieja quedó nula.
      final reintento = modelo.registrar(
        cedula: '3.945.216-8',
        correo: _sesionExito.correo,
        contrasenia: '123',
      );
      expect(modelo.estado, EstadoRegistrarse.enviando);
      expect(modelo.sesion, isNull);

      repo.pendientes.last.complete(_sesionExito);
      await reintento;
      expect(modelo.sesion, same(_sesionExito));
      modelo.dispose();
    });
  });
}
