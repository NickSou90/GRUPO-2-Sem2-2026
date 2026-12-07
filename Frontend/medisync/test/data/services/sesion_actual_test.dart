import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/services/sesion_actual.dart';
import 'package:medisync/domain/models/sesion.dart';

const Sesion _sesionDePrueba = Sesion(
  tokenAcceso: 'jwt-acceso-de-prueba',
  tokenRefresco: null,
  usuarioId: 'usr-0001',
  correo: 'juan.perez@dominio.com',
  nombreCompleto: 'Juan Pérez González',
  perfil: Perfil.PACIENTE,
);

const Sesion _otra = Sesion(
  tokenAcceso: 'jwt-otra',
  tokenRefresco: null,
  usuarioId: 'usr-0002',
  correo: 'maria.lopez@dominio.com',
  nombreCompleto: 'María López',
  perfil: Perfil.MEDICO,
);

void main() {
  group('SesionActual · acciones antes de cerrar', () {
    test('prepararCierre corre las acciones con la sesión vigente', () async {
      final sesionActual = SesionActual();
      addTearDown(sesionActual.dispose);
      final vistas = <Sesion>[];
      sesionActual.alCerrarSesion((s) async => vistas.add(s));
      sesionActual.guardar(_sesionDePrueba);

      await sesionActual.prepararCierre();

      expect(vistas, [same(_sesionDePrueba)]);
      expect(sesionActual.sesion, same(_sesionDePrueba));
    });

    test('sin sesión no corre nada', () async {
      final sesionActual = SesionActual();
      addTearDown(sesionActual.dispose);
      var llamadas = 0;
      sesionActual.alCerrarSesion((_) async => llamadas++);

      await sesionActual.prepararCierre();

      expect(llamadas, 0);
    });

    test('una acción que falla no frena a las siguientes', () async {
      final sesionActual = SesionActual();
      addTearDown(sesionActual.dispose);
      var segunda = false;
      sesionActual
        ..alCerrarSesion((_) async => throw Exception('falla'))
        ..alCerrarSesion((_) async => segunda = true)
        ..guardar(_otra);

      await expectLater(sesionActual.prepararCierre(), completes);
      expect(segunda, isTrue);
    });
  });

  group('SesionActual (§6.6, estado en memoria)', () {
    test('arranca sin sesión', () {
      final sesionActual = SesionActual();
      addTearDown(sesionActual.dispose);

      expect(sesionActual.sesion, isNull);
    });

    test('guardar → sesion no-null y listener notificado', () {
      final sesionActual = SesionActual();
      addTearDown(sesionActual.dispose);
      var notificaciones = 0;
      sesionActual.addListener(() => notificaciones++);

      sesionActual.guardar(_sesionDePrueba);

      expect(sesionActual.sesion, same(_sesionDePrueba));
      expect(notificaciones, 1);
    });

    test('cada guardar notifica y reemplaza la sesión anterior', () {
      final sesionActual = SesionActual();
      addTearDown(sesionActual.dispose);
      var notificaciones = 0;
      sesionActual.addListener(() => notificaciones++);

      sesionActual.guardar(_sesionDePrueba);
      sesionActual.guardar(_otra);

      expect(sesionActual.sesion, same(_otra));
      expect(notificaciones, 2);
    });

    test('limpiar → null y listener notificado', () {
      final sesionActual = SesionActual();
      addTearDown(sesionActual.dispose);
      sesionActual.guardar(_sesionDePrueba);
      var notificaciones = 0;
      sesionActual.addListener(() => notificaciones++);

      sesionActual.limpiar();

      expect(sesionActual.sesion, isNull);
      expect(notificaciones, 1);
    });
  });

  group('TokenProviderSesion (seam oficial TokenProvider)', () {
    test('con sesión entrega el tokenAcceso', () async {
      final sesionActual = SesionActual();
      addTearDown(sesionActual.dispose);
      sesionActual.guardar(_sesionDePrueba);

      final provider = TokenProviderSesion(sesionActual);

      expect(await provider.obtenerToken(), 'jwt-acceso-de-prueba');
    });

    test('sin sesión entrega null', () async {
      final sesionActual = SesionActual();
      addTearDown(sesionActual.dispose);

      final provider = TokenProviderSesion(sesionActual);

      expect(await provider.obtenerToken(), isNull);
    });

    test('tras limpiar entrega null (el token muere con la sesión)', () async {
      final sesionActual = SesionActual();
      addTearDown(sesionActual.dispose);
      sesionActual.guardar(_sesionDePrueba);
      final provider = TokenProviderSesion(sesionActual);

      sesionActual.limpiar();

      expect(await provider.obtenerToken(), isNull);
    });
  });

  group('SesionActual · alCambiarDeSesion', () {
    test('avisa al iniciar, al cambiar de cuenta y al cerrar sesión', () {
      final sesionActual = SesionActual();
      addTearDown(sesionActual.dispose);
      var avisos = 0;
      sesionActual.alCambiarDeSesion(() => avisos++);

      sesionActual.guardar(_sesionDePrueba);
      expect(avisos, 1);
      sesionActual.limpiar();
      expect(avisos, 2);
      sesionActual.guardar(_otra);
      expect(avisos, 3);
    });

    test('no avisa por la foto de perfil ni si la sesión no cambió', () {
      final sesionActual = SesionActual()..guardar(_sesionDePrueba);
      addTearDown(sesionActual.dispose);
      var avisos = 0;
      sesionActual.alCambiarDeSesion(() => avisos++);

      sesionActual.asignarFotoPerfil('https://fotos/perfil.png');
      sesionActual.asignarFotoPerfil(null);
      expect(avisos, 0);

      sesionActual.limpiar();
      sesionActual.limpiar(); // ya estaba cerrada
      expect(avisos, 1);
    });
  });
}
