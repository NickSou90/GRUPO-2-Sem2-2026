import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/services/sesion_actual.dart';
import 'package:medisync/domain/models/sesion.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/routing/rutas_roles.dart';

/// Guard web de los portales del personal (administrador, funcionario y
/// médico). En los tests `esClienteMovil` es true, así que el lado WEB se
/// prueba con la función pura y `clienteMovil: false`.
Sesion _sesion(Perfil perfil) => Sesion(
  tokenAcceso: 'token-de-prueba',
  tokenRefresco: null,
  usuarioId: 'usuario-0001',
  correo: 'usuario.de.prueba@medisync.com',
  nombreCompleto: 'usuario.de.prueba',
  perfil: perfil,
);

SesionActual _sesionActual(Perfil? perfil) {
  final sesion = SesionActual();
  addTearDown(sesion.dispose);
  if (perfil != null) sesion.guardar(_sesion(perfil));
  return sesion;
}

void main() {
  const personal = [Perfil.ADMINISTRADOR, Perfil.FUNCIONARIO, Perfil.MEDICO];

  test('sin SesionActual (modo demo/test) no redirige', () {
    for (final perfil in personal) {
      expect(
        guardPortalPersonal(sesion: null, perfil: perfil, clienteMovil: false),
        isNull,
      );
    }
  });

  test('WEB sin sesión iniciada → portal público (/)', () {
    for (final perfil in personal) {
      expect(
        guardPortalPersonal(
          sesion: _sesionActual(null),
          perfil: perfil,
          clienteMovil: false,
        ),
        RutaApp.inicio.path,
      );
    }
  });

  test('WEB con otro perfil → portal público (/)', () {
    expect(
      guardPortalPersonal(
        sesion: _sesionActual(Perfil.PACIENTE),
        perfil: Perfil.MEDICO,
        clienteMovil: false,
      ),
      RutaApp.inicio.path,
    );
    expect(
      guardPortalPersonal(
        sesion: _sesionActual(Perfil.FUNCIONARIO),
        perfil: Perfil.ADMINISTRADOR,
        clienteMovil: false,
      ),
      RutaApp.inicio.path,
    );
  });

  test('WEB con el perfil del portal → sin redirección', () {
    for (final perfil in personal) {
      expect(
        guardPortalPersonal(
          sesion: _sesionActual(perfil),
          perfil: perfil,
          clienteMovil: false,
        ),
        isNull,
      );
    }
  });

  test('en el cliente móvil no actúa', () {
    expect(
      guardPortalPersonal(
        sesion: _sesionActual(null),
        perfil: Perfil.MEDICO,
        clienteMovil: true,
      ),
      isNull,
    );
  });
}
