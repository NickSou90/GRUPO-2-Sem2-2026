import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/domain/models/sesion.dart';

/// DTO EXACTO del `SesionDTO` del backend (§8.1 del plan).
const Map<String, Object?> dtoCompleto = {
  'accessToken': 'jwt-acceso-de-prueba',
  'refreshToken': 'jwt-refresco-de-prueba',
  'usuarioId': 'usr-0001',
  'email': 'juan.perez@dominio.com',
  'nombreCompleto': 'Juan Pérez González',
  'perfil': 'PACIENTE',
};

void main() {
  group('Perfil.desdeNombre', () {
    test('parsea los cuatro perfiles siendo tolerante a espacios/mayúsculas', () {
      expect(Perfil.desdeNombre('PACIENTE'), Perfil.PACIENTE);
      expect(Perfil.desdeNombre('medico'), Perfil.MEDICO);
      expect(Perfil.desdeNombre(' funcionario '), Perfil.FUNCIONARIO);
      expect(Perfil.desdeNombre(' Administrador '), Perfil.ADMINISTRADOR);
      expect(Perfil.desdeNombre('PaCiEnTe'), Perfil.PACIENTE);
    });

    test('perfil desconocido → ArgumentError con el mensaje congelado', () {
      expect(() => Perfil.desdeNombre('SUPERADMIN'), throwsArgumentError);
      expect(() => Perfil.desdeNombre(''), throwsArgumentError);
      try {
        Perfil.desdeNombre('JEFE');
        fail('Esperaba ArgumentError por perfil desconocido.');
      } on ArgumentError catch (error) {
        expect(error.message, 'El servidor devolvió un perfil desconocido.');
      }
    });
  });

  group('Sesion.desdeJson', () {
    test('DTO completo (todas las claves) → Sesion correcta', () {
      final sesion = Sesion.desdeJson(dtoCompleto);

      expect(sesion.tokenAcceso, 'jwt-acceso-de-prueba');
      expect(sesion.tokenRefresco, 'jwt-refresco-de-prueba');
      expect(sesion.usuarioId, 'usr-0001');
      expect(sesion.correo, 'juan.perez@dominio.com');
      expect(sesion.nombreCompleto, 'Juan Pérez González');
      expect(sesion.perfil, Perfil.PACIENTE);
    });

    test('perfiles MEDICO/FUNCIONARIO/ADMINISTRADOR del backend parsea', () {
      const perfiles = {
        'MEDICO': Perfil.MEDICO,
        'FUNCIONARIO': Perfil.FUNCIONARIO,
        'ADMINISTRADOR': Perfil.ADMINISTRADOR,
      };
      perfiles.forEach((nombreBackend, esperado) {
        final sesion = Sesion.desdeJson({...dtoCompleto, 'perfil': nombreBackend});
        expect(sesion.perfil, esperado, reason: 'perfil $nombreBackend');
      });
    });

    test('refreshToken null → tokenRefresco null (código de hoy del backend)', () {
      final sesion = Sesion.desdeJson({...dtoCompleto, 'refreshToken': null});

      expect(sesion.tokenAcceso, 'jwt-acceso-de-prueba');
      expect(sesion.tokenRefresco, isNull);
    });

    test('nombreCompleto ausente → fallback al correo (nunca null en UI)', () {
      final dto = {...dtoCompleto}..remove('nombreCompleto');

      final sesion = Sesion.desdeJson(dto);

      expect(sesion.nombreCompleto, 'juan.perez@dominio.com');
    });

    test('perfil desconocido en el DTO → ArgumentError', () {
      expect(
        () => Sesion.desdeJson({...dtoCompleto, 'perfil': 'JEFE'}),
        throwsArgumentError,
      );
    });

    for (final clave in const ['accessToken', 'usuarioId', 'email', 'perfil']) {
      test('DTO sin $clave (clave esencial) → ArgumentError', () {
        final dto = {...dtoCompleto}..remove(clave);

        expect(() => Sesion.desdeJson(dto), throwsArgumentError);
      });
    }

    test('el mensaje de sesión malformada es el congelado del plan (§6.1)', () {
      try {
        Sesion.desdeJson({'email': 'juan.perez@dominio.com'});
        fail('Esperaba ArgumentError por faltar claves esenciales.');
      } on ArgumentError catch (error) {
        expect(error.message, 'La respuesta del servidor no es una sesión válida.');
      }
    });
  });
}
