import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/sesion_repo.dart';
import 'package:medisync/data/repositories/sesion_repo_demo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/sesion.dart';
import 'package:medisync/ui/compartidas/iniciar_sesion/iniciar_sesion_view_model.dart';
import 'package:medisync/ui/compartidas/iniciar_sesion/textos_iniciar_sesion.dart';

/// Fake del `SesionRepo` para tests del ViewModel: registra las llamadas
/// (§4.2.13: la validación preventiva NO debe llegar a llamarlo) y devuelve
/// lo configurado. Sin configuración, lanza fuerte (la llamada no debería
/// haber ocurrido).
class _SesionRepoFake implements SesionRepo {
  _SesionRepoFake({this.sesion, this.error});

  final List<(String, String)> llamadas = [];
  final Sesion? sesion;
  final ApiError? error;

  @override
  Future<Sesion> iniciarSesion({
    required String correo,
    required String clave,
  }) async {
    llamadas.add((correo, clave));
    final error = this.error;
    if (error != null) throw error;
    final sesion = this.sesion;
    if (sesion == null) {
      throw StateError('El fake no fue configurado para responder.');
    }
    return sesion;
  }

  @override
  Future<void> cerrarSesion() async {}
}

void main() {
  group('IniciarSesionViewModel — repo demo (sin red)', () {
    test('éxito: sesion no-null, estado exito, sin banner', () async {
      final vm = IniciarSesionViewModel(
        repositorio: const SesionRepoDemo(milisegundosLatencia: 0),
      );
      addTearDown(vm.dispose);

      await vm.ingresar(correo: 'paciente@medisync.com', clave: '123');

      expect(vm.sesion, isNotNull);
      expect(vm.sesion!.perfil, Perfil.PACIENTE);
      expect(vm.sesion!.correo, 'paciente@medisync.com');
      expect(vm.estado, EstadoIniciarSesion.exito);
      expect(vm.banner, isNull);
      expect(vm.ingresando, isFalse);
    });

    const erroresDemo = {
      'error@demo.medisync': 'El correo o la contraseña son incorrectos.',
      'error-bloqueo@demo.medisync': 'La cuenta todavía no fue activada. Actívela desde el enlace enviado a su correo.',
      'error-baja@demo.medisync':
          'La cuenta fue dada de baja. Comuníquese con la institución.',
      'falla-servicio@demo.medisync':
          'No es posible iniciar sesión en este momento.',
    };

    for (final entrada in erroresDemo.entries) {
      test(
        '${entrada.key} → banner con el mensaje EXACTO, estado error',
        () async {
          final vm = IniciarSesionViewModel(
            repositorio: const SesionRepoDemo(milisegundosLatencia: 0),
          );
          addTearDown(vm.dispose);

          await vm.ingresar(correo: entrada.key, clave: '123');

          expect(vm.banner, entrada.value);
          expect(vm.estado, EstadoIniciarSesion.error);
          expect(vm.sesion, isNull);
          expect(vm.ingresando, isFalse);
        },
      );
    }
  });

  group('IniciarSesionViewModel — repo inyectado (fake)', () {
    test('delega en el repositorio con los datos del formulario', () async {
      final fake = _SesionRepoFake(
        sesion: const Sesion(
          tokenAcceso: 'jwt-de-prueba',
          tokenRefresco: null,
          usuarioId: 'u-1',
          correo: 'medico@demo.medisync',
          nombreCompleto: 'Médico de Prueba',
          perfil: Perfil.MEDICO,
        ),
      );
      final vm = IniciarSesionViewModel(repositorio: fake);
      addTearDown(vm.dispose);

      await vm.ingresar(correo: 'medico@demo.medisync', clave: 'clave123');

      expect(fake.llamadas, equals([('medico@demo.medisync', 'clave123')]));
      expect(vm.estado, EstadoIniciarSesion.exito);
      expect(vm.sesion!.perfil, Perfil.MEDICO);
      expect(vm.banner, isNull);
    });

    test(
      'validación preventiva: campos vacíos → bannerValidacion y CERO llamadas',
      () async {
        final fake = _SesionRepoFake();
        final vm = IniciarSesionViewModel(repositorio: fake);
        addTearDown(vm.dispose);

        await vm.ingresar(correo: '   ', clave: '');

        expect(vm.banner, TextosIniciarSesion.bannerValidacion);
        expect(vm.estado, EstadoIniciarSesion.error);
        expect(vm.sesion, isNull);
        expect(fake.llamadas, isEmpty);
      },
    );

    test(
      'falla del repo → banner con mensajeDeBackend y estado error',
      () async {
        final fake = _SesionRepoFake(
          error: const ErrorSesion('Detalle del backend.', 403),
        );
        final vm = IniciarSesionViewModel(repositorio: fake);
        addTearDown(vm.dispose);

        await vm.ingresar(correo: 'alguien@dominio.com', clave: 'clave');

        expect(fake.llamadas, hasLength(1));
        expect(vm.banner, 'Detalle del backend.');
        expect(vm.estado, EstadoIniciarSesion.error);
        expect(vm.sesion, isNull);
      },
    );
  });

  group('IniciarSesionViewModel — perfilesPermitidos', () {
    Sesion sesionDe(Perfil perfil) => Sesion(
      tokenAcceso: 'jwt-${perfil.name}',
      tokenRefresco: null,
      usuarioId: 'u-1',
      correo: 'alguien@dominio.com',
      nombreCompleto: 'Alguien',
      perfil: perfil,
    );

    test('perfil permitido → éxito y no revoca', () async {
      final revocadas = <Sesion>[];
      final vm = IniciarSesionViewModel(
        repositorio: _SesionRepoFake(sesion: sesionDe(Perfil.PACIENTE)),
        perfilesPermitidos: const {Perfil.PACIENTE},
        revocarSesionRechazada: (s) async => revocadas.add(s),
      );
      addTearDown(vm.dispose);

      await vm.ingresar(correo: 'alguien@dominio.com', clave: 'clave');

      expect(vm.estado, EstadoIniciarSesion.exito);
      expect(vm.sesion!.perfil, Perfil.PACIENTE);
      expect(vm.banner, isNull);
      expect(revocadas, isEmpty);
    });

    for (final perfil in [
      Perfil.MEDICO,
      Perfil.FUNCIONARIO,
      Perfil.ADMINISTRADOR,
    ]) {
      test('${perfil.name} no permitido → banner, sin sesión y la revoca',
          () async {
        final revocadas = <Sesion>[];
        final vm = IniciarSesionViewModel(
          repositorio: _SesionRepoFake(sesion: sesionDe(perfil)),
          perfilesPermitidos: const {Perfil.PACIENTE},
          revocarSesionRechazada: (s) async => revocadas.add(s),
        );
        addTearDown(vm.dispose);

        await vm.ingresar(correo: 'alguien@dominio.com', clave: 'clave');

        expect(vm.estado, EstadoIniciarSesion.error);
        expect(vm.sesion, isNull);
        expect(vm.banner, TextosIniciarSesion.bannerPerfilNoPermitido);
        expect(revocadas.single.tokenAcceso, 'jwt-${perfil.name}');
      });
    }

    test('si la revocación falla, el rechazo se mantiene sin excepción',
        () async {
      final vm = IniciarSesionViewModel(
        repositorio: _SesionRepoFake(sesion: sesionDe(Perfil.MEDICO)),
        perfilesPermitidos: const {Perfil.PACIENTE},
        revocarSesionRechazada: (_) async =>
            throw const ErrorServidor('caído'),
      );
      addTearDown(vm.dispose);

      await vm.ingresar(correo: 'alguien@dominio.com', clave: 'clave');
      await Future<void>.delayed(Duration.zero);

      expect(vm.estado, EstadoIniciarSesion.error);
      expect(vm.banner, TextosIniciarSesion.bannerPerfilNoPermitido);
    });
  });

  group('IniciarSesionViewModel — descartarBanner', () {
    test('limpia el banner y pasa a inactivo', () async {
      final vm = IniciarSesionViewModel(
        repositorio: const SesionRepoDemo(milisegundosLatencia: 0),
      );
      addTearDown(vm.dispose);
      await vm.ingresar(correo: 'error@demo.medisync', clave: '123');
      expect(vm.banner, isNotNull);

      vm.descartarBanner();

      expect(vm.banner, isNull);
      expect(vm.estado, EstadoIniciarSesion.inactivo);
      expect(vm.ingresando, isFalse);
    });

    test('sin banner previo no cambia el estado', () {
      final vm = IniciarSesionViewModel(
        repositorio: const SesionRepoDemo(milisegundosLatencia: 0),
      );
      addTearDown(vm.dispose);

      vm.descartarBanner();

      expect(vm.estado, EstadoIniciarSesion.inactivo);
      expect(vm.banner, isNull);
    });
  });
}
