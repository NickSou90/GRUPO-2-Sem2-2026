import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/datos_demo_padron.dart';
import 'package:medisync/data/repositories/registro_repo_mock.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/sesion.dart';

void main() {
  const repo = RegistroRepoMock();

  // Entrada del padrón demo libre de duplicados (3.945.216-8, Lucía).
  final cedulaPadron = padronDemoPacientes[1].cedula; // '39452168'
  final correoPadron = padronDemoPacientes[1].correo;

  group('RegistroRepoMock · éxito (mock: loguea directo)', () {
    test('cédula del padrón + correo nuevo → Sesion de PACIENTE', () async {
      final sesion = await repo.registrarPaciente(
        cedula: cedulaPadron,
        email: correoPadron,
        password: '123',
      );

      expect(sesion.perfil, Perfil.PACIENTE);
      expect(sesion.correo, correoPadron);
      expect(sesion.usuarioId, 'paciente-$cedulaPadron');
      // Nombre derivable del correo (nunca hardcodear usuarios del mockup).
      expect(sesion.nombreCompleto, 'lucia.fernandez');
      expect(sesion.tokenAcceso, 'token-demo-no-real');
    });

    test('acepta la cédula con máscara ligera (puntos y guion del mock)',
        () async {
      // El padrón guarda solo dígitos: '39452168' == 3.945.216-8.
      final sesion = await repo.registrarPaciente(
        cedula: '3.945.216-8',
        email: correoPadron,
        password: '123',
      );
      expect(sesion.correo, correoPadron);
    });

    test(r'acepta la cédula de 8 dígitos (mock: /^\d{7,8}$/)', () async {
      // 9.123.845-6 (8 dígitos) con su propio correo del padrón.
      final sesion = await repo.registrarPaciente(
        cedula: '9.123.845-6'.replaceAll(RegExp(r'[.\-]'), ''),
        email: padronDemoPacientes[4].correo,
        password: '123',
      );
      expect(sesion.perfil, Perfil.PACIENTE);
    });
  });

  group('RegistroRepoMock · los 4 errores demo (mensajes EXACTOS del mock)',
      () {
    test('cédula inválida (fuera de 7-8 dígitos)', () async {
      expect(
        () => repo.registrarPaciente(
          cedula: '1.234.5-7', // 6 dígitos tras normalizar
          email: correoPadron,
          password: '123',
        ),
        throwsA(
          isA<ErrorDatosInvalidos>()
              .having(
                (e) => e.mensajeDeBackend,
                'mensaje',
                'Ingresa la cédula completa, incluido el dígito verificador '
                '(7 u 8 dígitos).',
              )
              .having((e) => e.status, 'status', 400),
        ),
      );
    });

    test(r'correo inválido (regex del mock /^[^\s@]+@[^\s@]+\.[^\s@]+$)',
        () async {
      expect(
        () => repo.registrarPaciente(
          cedula: cedulaPadron,
          email: 'no-es-un-correo',
          password: '123',
        ),
        throwsA(
          isA<ErrorDatosInvalidos>()
              .having(
                (e) => e.mensajeDeBackend,
                'mensaje',
                'Ingresa un correo electrónico válido.',
              )
              .having((e) => e.status, 'status', 400),
        ),
      );
    });

    test('fuera del padrón (cédula y correo no coinciden con una entrada)',
        () async {
      expect(
        () => repo.registrarPaciente(
          cedula: '7.625.041-8', // válida, pero sin alta en el padrón
          email: 'alguien.desconocido@example.com',
          password: '123',
        ),
        throwsA(
          isA<ErrorSesion>()
              .having(
                (e) => e.mensajeDeBackend,
                'mensaje',
                'No estás habilitado para registrarte. La cédula y el correo '
                'deben coincidir con el padrón de la institución. Comunícate '
                'con la institución para revisar tus datos.',
              )
              .having((e) => e.status, 'status', 403),
        ),
      );
    });

    test('duplicado por correo (ya registrado en las cuentas demo)', () async {
      // Correo de la cuenta demo paciente (Romina) con otra cédula del
      // padrón: el correo ya existe → mensaje exacto de validarDuplicados.
      expect(
        () => repo.registrarPaciente(
          cedula: cedulaPadron,
          email: 'paciente@medisync.com',
          password: '123',
        ),
        throwsA(
          isA<ErrorConflicto>()
              .having(
                (e) => e.mensajeDeBackend,
                'mensaje',
                'Ya existe un registro con este correo electrónico.',
              )
              .having((e) => e.status, 'status', 409),
        ),
      );
    });

    test('duplicado por cédula (ya registrada en las cuentas demo)', () async {
      // Cédula de Romina (4.821.934-2, en el padrón y en las cuentas demo)
      // con un correo nuevo: la cédula ya existe.
      expect(
        () => repo.registrarPaciente(
          cedula: '4.821.934-2',
          email: 'correo.nuevo@example.com',
          password: '123',
        ),
        throwsA(
          isA<ErrorConflicto>()
              .having(
                (e) => e.mensajeDeBackend,
                'mensaje',
                'Ya existe un registro con esta cédula.',
              )
              .having((e) => e.status, 'status', 409),
        ),
      );
    });
  });

  group('RegistroRepoMock · validaciones previas del mock', () {
    test('contraseña vacía → texto combinado del mock (`registrarPaciente`)',
        () async {
      expect(
        () => repo.registrarPaciente(
          cedula: cedulaPadron,
          email: correoPadron,
          password: '   ',
        ),
        throwsA(
          isA<ErrorDatosInvalidos>().having(
            (e) => e.mensajeDeBackend,
            'mensaje',
            'Ingresa una cédula completa, un correo válido y una contraseña.',
          ),
        ),
      );
    });

    test('el correo se normaliza (trim + minúsculas) antes de comparar',
        () async {
      final sesion = await repo.registrarPaciente(
        cedula: cedulaPadron,
        email: '  ${correoPadron.toUpperCase()}',
        password: '123',
      );
      expect(sesion.correo, correoPadron);
    });
  });
}
