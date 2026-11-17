import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/services/sesion_actual.dart';
import 'package:medisync/domain/models/sesion.dart';

Sesion _sesion(String id) => Sesion(
  tokenAcceso: 'jwt-$id',
  tokenRefresco: null,
  usuarioId: id,
  correo: '$id@dominio.com',
  nombreCompleto: 'Usuario $id',
  perfil: Perfil.MEDICO,
);

void main() {
  test('sin sesión no consulta la foto', () async {
    var consultas = 0;
    await SesionActual().cargarFotoPerfilSiFalta(() async {
      consultas++;
      return 'https://x';
    });
    expect(consultas, 0);
  });

  test('varias barras a la vez → una sola consulta', () async {
    final sesion = SesionActual()..guardar(_sesion('1'));
    final respuesta = Completer<String?>();
    var consultas = 0;
    Future<String?> obtener() {
      consultas++;
      return respuesta.future;
    }

    final a = sesion.cargarFotoPerfilSiFalta(obtener);
    final b = sesion.cargarFotoPerfilSiFalta(obtener);
    respuesta.complete('https://storage/a.png');
    await Future.wait([a, b]);

    expect(consultas, 1);
    expect(sesion.urlFotoPerfil, 'https://storage/a.png');
    expect(sesion.fotoPerfilConocida, isTrue);

    // ya conocida: no se vuelve a consultar
    await sesion.cargarFotoPerfilSiFalta(obtener);
    expect(consultas, 1);
  });

  test('si la consulta falla queda desconocida y se reintenta', () async {
    final sesion = SesionActual()..guardar(_sesion('1'));
    await sesion.cargarFotoPerfilSiFalta(() async => throw Exception('red'));
    expect(sesion.fotoPerfilConocida, isFalse);

    await sesion.cargarFotoPerfilSiFalta(() async => 'https://storage/a.png');
    expect(sesion.urlFotoPerfil, 'https://storage/a.png');
  });

  test('cerrar sesión o entrar con otro usuario olvida la foto', () async {
    final sesion = SesionActual()..guardar(_sesion('1'));
    sesion.asignarFotoPerfil('https://storage/a.png');

    sesion.guardar(_sesion('2'));
    expect(sesion.urlFotoPerfil, isNull);
    expect(sesion.fotoPerfilConocida, isFalse);

    sesion.asignarFotoPerfil('https://storage/b.png');
    sesion.limpiar();
    expect(sesion.urlFotoPerfil, isNull);
  });

  test(
    'una respuesta que llega después de cerrar sesión se descarta',
    () async {
      final sesion = SesionActual()..guardar(_sesion('1'));
      final respuesta = Completer<String?>();
      final carga = sesion.cargarFotoPerfilSiFalta(() => respuesta.future);

      sesion.limpiar();
      respuesta.complete('https://storage/de-otro.png');
      await carga;

      expect(sesion.urlFotoPerfil, isNull);
    },
  );

  test('sincronizar conserva la URL si sigue habiendo foto', () {
    final sesion = SesionActual()..guardar(_sesion('1'));
    sesion.asignarFotoPerfil('https://storage/a.png?firma=1');

    // otra URL firmada de la misma foto: no se reemplaza (sin parpadeo)
    sesion.sincronizarFotoPerfil('https://storage/a.png?firma=2');
    expect(sesion.urlFotoPerfil, 'https://storage/a.png?firma=1');

    // la foto se eliminó desde otro lado: sí se refleja
    sesion.sincronizarFotoPerfil(null);
    expect(sesion.urlFotoPerfil, isNull);
  });
}
