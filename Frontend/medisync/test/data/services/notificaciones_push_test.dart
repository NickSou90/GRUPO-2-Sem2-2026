import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/dispositivos_repo.dart';
import 'package:medisync/data/services/notificaciones_push.dart';
import 'package:medisync/data/services/sesion_actual.dart';
import 'package:medisync/domain/models/sesion.dart';

Sesion _sesion(Perfil perfil, {String token = 'jwt-paciente'}) => Sesion(
      tokenAcceso: token,
      tokenRefresco: null,
      usuarioId: 'usr-1',
      correo: 'paciente@dominio.com',
      nombreCompleto: 'Paciente Prueba',
      perfil: perfil,
    );

class _ProveedorFake implements ProveedorPush {
  bool permiso = true;
  String? token = 'tok-1';
  int pedidosDePermiso = 0;
  final renovados = StreamController<String>.broadcast();
  final mensajes = StreamController<MensajePush>.broadcast();

  @override
  Future<bool> pedirPermiso() async {
    pedidosDePermiso++;
    return permiso;
  }

  @override
  Future<String?> obtenerToken() async => token;

  @override
  Stream<String> get tokenRenovado => renovados.stream;

  @override
  Stream<MensajePush> get mensajesEnPrimerPlano => mensajes.stream;
}

class _RepoFake implements DispositivosRepo {
  final llamadas = <String>[];
  final tokensDeAcceso = <String>[];
  bool falla = false;

  @override
  Future<void> registrar(String token) async {
    if (falla) throw Exception('sin red');
    llamadas.add('registrar:$token');
  }

  @override
  Future<void> darDeBaja(String token) async {
    if (falla) throw Exception('sin red');
    llamadas.add('baja:$token');
  }
}

void main() {
  late SesionActual sesionActual;
  late _ProveedorFake proveedor;
  late _RepoFake repo;
  late NotificacionesPush push;
  late List<MensajePush> recibidos;

  setUp(() {
    sesionActual = SesionActual();
    proveedor = _ProveedorFake();
    repo = _RepoFake();
    recibidos = [];
    push = NotificacionesPush(
      sesion: sesionActual,
      proveedor: proveedor,
      repoPara: (sesion) {
        repo.tokensDeAcceso.add(sesion.tokenAcceso);
        return repo;
      },
      alRecibirEnPrimerPlano: recibidos.add,
    )..iniciar();
  });

  tearDown(() {
    push.dispose();
    sesionActual.dispose();
  });

  // Deja correr los futures pendientes (registro asíncrono).
  Future<void> esperar() => Future<void>.delayed(Duration.zero);

  group('NotificacionesPush · registro', () {
    test('login de PACIENTE → pide permiso y registra el token', () async {
      sesionActual.guardar(_sesion(Perfil.PACIENTE));
      await esperar();

      expect(proveedor.pedidosDePermiso, 1);
      expect(repo.llamadas, ['registrar:tok-1']);
      expect(repo.tokensDeAcceso, ['jwt-paciente']);
      expect(push.tokenRegistrado, 'tok-1');
    });

    test('otros perfiles no piden permiso ni registran', () async {
      sesionActual.guardar(_sesion(Perfil.MEDICO));
      await esperar();

      expect(proveedor.pedidosDePermiso, 0);
      expect(repo.llamadas, isEmpty);
    });

    test('permiso denegado → no registra', () async {
      proveedor.permiso = false;
      sesionActual.guardar(_sesion(Perfil.PACIENTE));
      await esperar();

      expect(repo.llamadas, isEmpty);
      expect(push.tokenRegistrado, isNull);
    });

    test('sin token del servicio → no registra', () async {
      proveedor.token = null;
      sesionActual.guardar(_sesion(Perfil.PACIENTE));
      await esperar();

      expect(repo.llamadas, isEmpty);
    });

    test('un error de red no rompe nada y no deja token registrado', () async {
      repo.falla = true;
      sesionActual.guardar(_sesion(Perfil.PACIENTE));
      await esperar();

      expect(push.tokenRegistrado, isNull);
    });

    test('otras notificaciones de la sesión (p. ej. foto) no re-registran',
        () async {
      sesionActual.guardar(_sesion(Perfil.PACIENTE));
      await esperar();
      sesionActual.asignarFotoPerfil('https://foto');
      await esperar();

      expect(repo.llamadas, ['registrar:tok-1']);
    });

    test('token renovado con sesión de paciente → registra el nuevo', () async {
      sesionActual.guardar(_sesion(Perfil.PACIENTE));
      await esperar();

      proveedor.renovados.add('tok-2');
      await esperar();
      await esperar();

      expect(repo.llamadas, ['registrar:tok-1', 'registrar:tok-2']);
      expect(push.tokenRegistrado, 'tok-2');
    });

    test('token renovado sin sesión → no hace nada', () async {
      proveedor.renovados.add('tok-2');
      await esperar();

      expect(repo.llamadas, isEmpty);
    });
  });

  group('NotificacionesPush · baja al cerrar sesión', () {
    test('prepararCierre da de baja el token con la sesión vigente', () async {
      sesionActual.guardar(_sesion(Perfil.PACIENTE));
      await esperar();

      await sesionActual.prepararCierre();
      sesionActual.limpiar();

      expect(repo.llamadas, ['registrar:tok-1', 'baja:tok-1']);
      expect(repo.tokensDeAcceso, ['jwt-paciente', 'jwt-paciente']);
      expect(push.tokenRegistrado, isNull);
    });

    test('si el registro sigue en curso, la baja lo espera', () async {
      sesionActual.guardar(_sesion(Perfil.PACIENTE));
      // sin esperar: el cierre llega mientras se registra
      await sesionActual.prepararCierre();

      expect(repo.llamadas, ['registrar:tok-1', 'baja:tok-1']);
    });

    test('sin token registrado no llama a la baja', () async {
      sesionActual.guardar(_sesion(Perfil.MEDICO));
      await esperar();

      await sesionActual.prepararCierre();

      expect(repo.llamadas, isEmpty);
    });

    test('un error en la baja no impide el cierre', () async {
      sesionActual.guardar(_sesion(Perfil.PACIENTE));
      await esperar();
      repo.falla = true;

      await expectLater(sesionActual.prepararCierre(), completes);
    });

    test('nuevo login después del cierre vuelve a registrar', () async {
      sesionActual.guardar(_sesion(Perfil.PACIENTE));
      await esperar();
      await sesionActual.prepararCierre();
      sesionActual.limpiar();

      sesionActual.guardar(_sesion(Perfil.PACIENTE, token: 'jwt-2'));
      await esperar();

      expect(repo.llamadas, ['registrar:tok-1', 'baja:tok-1', 'registrar:tok-1']);
      expect(repo.tokensDeAcceso.last, 'jwt-2');
    });
  });

  test('push con la app abierta → se entrega al callback', () async {
    proveedor.mensajes.add(
      const MensajePush(titulo: 'Recordatorio', cuerpo: 'Mañana 10:00'),
    );
    await esperar();

    expect(recibidos.single.titulo, 'Recordatorio');
    expect(recibidos.single.cuerpo, 'Mañana 10:00');
  });
}
