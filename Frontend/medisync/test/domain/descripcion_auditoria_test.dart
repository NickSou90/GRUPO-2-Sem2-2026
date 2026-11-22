import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/domain/descripcion_auditoria.dart';
import 'package:medisync/domain/models/catalogos.dart';
import 'package:medisync/domain/models/registro_auditoria.dart';

RegistroAuditoria registro(
  String tabla,
  OperacionAuditoria operacion, {
  Map<String, Object?>? antes,
  Map<String, Object?>? despues,
  bool sistema = false,
  String? actorNombre = 'Ana Pérez',
  String? proceso,
}) => RegistroAuditoria(
  id: 1,
  fecha: DateTime(2026, 11, 20, 10, 30),
  tabla: tabla,
  operacion: operacion,
  esSistema: sistema,
  filaId: const {'id': 12},
  usuarioId: sistema ? null : 7,
  actorNombre: sistema ? null : actorNombre,
  actorPerfil: sistema ? null : Perfil.paciente,
  procesoSistema: proceso,
  datosAnteriores: antes,
  datosNuevos: despues,
);

void main() {
  group('accionAuditoria', () {
    test('alta, modificación y baja genéricas por tabla', () {
      expect(
        accionAuditoria(registro('reserva_orden', OperacionAuditoria.alta)),
        'Creó una reserva',
      );
      expect(
        accionAuditoria(registro('consulta', OperacionAuditoria.modificacion,
            antes: {'a': 1}, despues: {'a': 2})),
        'Modificó una consulta',
      );
      expect(
        accionAuditoria(registro('anuncio', OperacionAuditoria.baja)),
        'Eliminó un anuncio',
      );
    });

    test('los cambios de estado se nombran como la acción del usuario', () {
      expect(
        accionAuditoria(registro('reserva_orden', OperacionAuditoria.modificacion,
            antes: {'estado': 'RESERVADO'}, despues: {'estado': 'CANCELADO'})),
        'Canceló una reserva',
      );
      expect(
        accionAuditoria(registro('reserva_orden', OperacionAuditoria.modificacion,
            antes: {'estado': 'RESERVADO'}, despues: {'estado': 'EMITIDO'})),
        'Emitió una orden',
      );
      expect(
        accionAuditoria(registro('turno_semanal', OperacionAuditoria.modificacion,
            antes: {'estado': 'HABILITADO'},
            despues: {'estado': 'SUSPENDIDO_TEMPORAL'})),
        'Suspendió un turno',
      );
      expect(
        accionAuditoria(registro('usuario', OperacionAuditoria.modificacion,
            antes: {'activo': true}, despues: {'activo': false})),
        'Dio de baja un usuario',
      );
    });

    test('registro y activación se nombran como acción de la persona', () {
      expect(
        accionAuditoria(registro('paciente', OperacionAuditoria.modificacion,
            antes: {'registrado': false}, despues: {'registrado': true},
            proceso: 'REGISTRO_PACIENTE')),
        'Se registró en el sistema',
      );
      expect(
        accionAuditoria(registro('usuario', OperacionAuditoria.modificacion,
            antes: {'a': 1}, despues: {'a': 2}, proceso: 'ACTIVACION_CUENTA')),
        'Activó su cuenta',
      );
    });

    test('modificar datos personales: propios o de otro usuario', () {
      RegistroAuditoria cambio(int autor, int fila) => RegistroAuditoria(
        id: 1,
        fecha: DateTime(2026, 11, 21),
        tabla: 'paciente',
        operacion: OperacionAuditoria.modificacion,
        esSistema: false,
        usuarioId: autor,
        filaId: {'id': fila},
        datosAnteriores: const {'notificaciones_email': true},
        datosNuevos: const {'notificaciones_email': false},
      );

      expect(accionAuditoria(cambio(7, 7)), 'Modificó sus datos');
      expect(accionAuditoria(cambio(3, 7)), 'Modificó datos de otro usuario');
    });

    test('sobre sí mismo no repite quién; sobre otro, solo nombre y CI', () {
      RegistroAuditoria cambio(int autor) => RegistroAuditoria(
        id: 1,
        fecha: DateTime(2026, 11, 21),
        tabla: 'paciente',
        operacion: OperacionAuditoria.modificacion,
        esSistema: false,
        usuarioId: autor,
        filaId: const {'id': 7},
        objeto: 'Juan Pérez (CI 123)',
      );

      expect(objetoAuditoria(cambio(7)), isNull);
      expect(objetoAuditoria(cambio(3)), 'Juan Pérez (CI 123)');
    });

    test('cambiar solo la foto de perfil tiene su frase y no repite etiqueta',
        () {
      RegistroAuditoria foto(int autor, String nueva) => RegistroAuditoria(
        id: 1,
        fecha: DateTime(2026, 11, 21),
        tabla: 'usuario',
        operacion: OperacionAuditoria.modificacion,
        esSistema: false,
        usuarioId: autor,
        filaId: const {'id': 7},
        datosAnteriores: const {'id': 7, 'foto_perfil': 'Foto anterior'},
        datosNuevos: {'id': 7, 'foto_perfil': nueva},
      );

      expect(accionAuditoria(foto(7, 'Foto nueva')), 'Cambió su foto de perfil');
      expect(accionAuditoria(foto(7, 'Sin foto')), 'Quitó su foto de perfil');
      expect(accionAuditoria(foto(3, 'Foto nueva')),
          'Cambió la foto de perfil de otro usuario');
      expect(cambiosAuditoria(foto(7, 'Foto nueva')), isEmpty);
    });

    test('anuncios: las imágenes de la operación van como cantidad', () {
      RegistroAuditoria anuncio(String tabla, OperacionAuditoria operacion,
              int agregadas, int quitadas) =>
          RegistroAuditoria(
            id: 1,
            fecha: DateTime(2026, 11, 21),
            tabla: tabla,
            operacion: operacion,
            esSistema: false,
            imagenesAgregadas: agregadas,
            imagenesQuitadas: quitadas,
          );

      expect(accionAuditoria(anuncio('anuncio', OperacionAuditoria.alta, 2, 0)),
          'Publicó un anuncio con 2 imágenes');
      expect(accionAuditoria(anuncio('anuncio', OperacionAuditoria.alta, 0, 0)),
          'Publicó un anuncio');
      expect(
          accionAuditoria(anuncio('anuncio_imagen', OperacionAuditoria.alta, 1, 0)),
          'Agregó 1 imagen a un anuncio');
      expect(
          accionAuditoria(anuncio('anuncio_imagen', OperacionAuditoria.baja, 0, 2)),
          'Quitó 2 imágenes de un anuncio');
      expect(
          accionAuditoria(anuncio('anuncio_imagen', OperacionAuditoria.baja, 1, 1)),
          'Cambió las imágenes de un anuncio (agregó 1, quitó 1)');
    });

    test('una tabla desconocida usa una frase genérica', () {
      expect(
        accionAuditoria(registro('tabla_nueva', OperacionAuditoria.alta)),
        'Creó un registro de tabla nueva',
      );
    });
  });

  test('objetoAuditoria usa la descripción del backend o cae al id', () {
    expect(
      objetoAuditoria(registro('reserva_orden', OperacionAuditoria.alta)),
      'Reserva #12',
    );
    final descrito = RegistroAuditoria(
      id: 1,
      fecha: DateTime(2026, 11, 20),
      tabla: 'paciente',
      operacion: OperacionAuditoria.modificacion,
      esSistema: false,
      objeto: 'Paciente Juan Pérez (CI 123)',
    );
    expect(objetoAuditoria(descrito), 'Paciente Juan Pérez (CI 123)');
  });

  test('los ids de los campos modificados se muestran con su nombre', () {
    final emitida = RegistroAuditoria(
      id: 1,
      fecha: DateTime(2026, 11, 20),
      tabla: 'reserva_orden',
      operacion: OperacionAuditoria.modificacion,
      esSistema: false,
      datosAnteriores: const {'estado': 'RESERVADO', 'id_funcionario': null, 'id_turno': 3},
      datosNuevos: const {'estado': 'EMITIDO', 'id_funcionario': 9, 'id_turno': 4},
      referencias: const {'usuario:9': 'Marta Ruiz (CI 2)', 'turno:3': 'Lunes 08:00–12:00'},
    );

    final cambios = {for (final c in cambiosAuditoria(emitida)) c.campo: c};
    expect(cambios['Funcionario']!.antes, '—');
    expect(cambios['Funcionario']!.despues, 'Marta Ruiz (CI 2)');
    expect(cambios['Turno']!.antes, 'Lunes 08:00–12:00');
    // sin nombre resuelto (fila borrada) queda el id
    expect(cambios['Turno']!.despues, '#4');
  });

  group('autorAuditoria', () {
    test('usuario, cuenta eliminada y sistema', () {
      expect(autorAuditoria(registro('pase', OperacionAuditoria.alta)), 'Ana Pérez');
      expect(
        autorAuditoria(
          registro('pase', OperacionAuditoria.alta, actorNombre: null),
        ),
        'Usuario #7 (cuenta eliminada)',
      );
      expect(
        autorAuditoria(registro('usuario', OperacionAuditoria.alta,
            sistema: true, proceso: 'REGISTRO_PACIENTE')),
        'Sistema · Registro paciente',
      );
    });
  });

  test('cambiosAuditoria lista solo lo que cambió, sin columnas técnicas', () {
    final cambios = cambiosAuditoria(
      registro(
        'usuario',
        OperacionAuditoria.modificacion,
        antes: {'id': 7, 'telefono': '099', 'activo': true, 'auth_id': 'a'},
        despues: {'id': 7, 'telefono': '098', 'activo': true, 'auth_id': 'b'},
      ),
    );

    expect(cambios, hasLength(1));
    expect(cambios.single.campo, 'Telefono');
    expect(cambios.single.antes, '099');
    expect(cambios.single.despues, '098');
    expect(
      cambiosAuditoria(registro('usuario', OperacionAuditoria.alta,
          despues: {'telefono': '099'})),
      isEmpty,
    );
  });
}
