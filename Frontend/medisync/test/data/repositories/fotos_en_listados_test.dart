import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/agenda_medica_repo.dart';
import 'package:medisync/data/repositories/reserva_repo_http.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/token_provider.dart';
import 'package:medisync/domain/models/agenda.dart';
import 'package:medisync/domain/models/catalogos.dart';
import 'package:medisync/domain/models/consulta_clinica.dart';
import 'package:medisync/domain/models/orden_emision.dart';
import 'package:medisync/domain/models/preview_suspension.dart';
import 'package:medisync/domain/models/turno.dart' as t;
import 'package:medisync/domain/models/url_foto.dart';

/// Fotos de perfil en los listados: cada DTO del backend trae una URL
/// firmada (o null) y el frontend la conserva hasta la tarjeta.
const _url = 'https://storage.test/perfiles/a.png?token=1';

ApiClient _api(http.Client cliente) => ApiClient(
  tokenProvider: const TokenProviderFijo('jwt'),
  baseUrl: 'http://backend.local',
  cliente: cliente,
);

http.Response _json(Object cuerpo) => http.Response(
  jsonEncode(cuerpo),
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  group('urlFotoDe', () {
    test('null, vacía o no texto → sin foto', () {
      expect(urlFotoDe(null), isNull);
      expect(urlFotoDe('  '), isNull);
      expect(urlFotoDe(42), isNull);
      expect(urlFotoDe(_url), _url);
    });
  });

  group('modelos', () {
    test('Usuario (listado del admin)', () {
      Map<String, Object?> json([Object? url]) => {
        'id': 1,
        'cedula': '12345678',
        'nombre': 'Ana',
        'apellido': 'Pérez',
        'email': 'ana@x.uy',
        'perfil': 'MEDICO',
        'urlFotoPerfil': url,
      };
      expect(Usuario.fromJson(json(_url)).urlFotoPerfil, _url);
      expect(Usuario.fromJson(json()).urlFotoPerfil, isNull);
    });

    test('médicos del formulario de alta de turno', () {
      final datos = t.DatosFormularioAlta.fromJson({
        'especialidades': <Object?>[],
        'consultorios': <Object?>[],
        'medicos': [
          {
            'id': 7,
            'nombre': 'Marta',
            'apellido': 'Suárez',
            'urlFotoPerfil': _url,
          },
          {'id': 8, 'nombre': 'Luis', 'apellido': 'Gil'},
        ],
      });
      expect(datos.medicos[0].urlFoto, _url);
      expect(datos.medicos[1].urlFoto, isNull);
    });

    test('pacientes afectados por la suspensión', () {
      final reserva = ReservaDeTurno.fromJson({
        'reservaId': 1,
        'numeroEnTurno': 2,
        'nombrePaciente': 'Ana Pérez',
        'cedulaPaciente': '12345678',
        'estado': 'RESERVADO',
        'pacienteId': 90,
        'urlFotoPaciente': _url,
      });
      expect(reserva.urlFotoPaciente, _url);
    });

    test('reserva para emitir: foto del paciente y del médico', () {
      final reserva = ReservaParaEmision.fromJson({
        'identificador': 1,
        'numero': 2,
        'fecha': '2026-11-16',
        'hora': '09:30:00',
        'paciente': 'Ana Pérez',
        'cedula': '12345678',
        'especialidad': 'Cardiología',
        'medico': 'Marta Suárez',
        'consultorio': 'Consultorio 3',
        'estado': 'RESERVADO',
        'urlFotoPaciente': 'https://s/p',
        'urlFotoMedico': 'https://s/m',
      });
      expect(reserva.urlFotoPaciente, 'https://s/p');
      expect(reserva.urlFotoMedico, 'https://s/m');
    });

    test('historia clínica: resumen y detalle traen la foto del médico', () {
      final resumen = ConsultaClinica.desdeConsultaResumenDto({
        'id': 5,
        'fecha': '2026-11-04',
        'nombreMedico': 'Marta Suárez',
        'especialidad': 'Cardiología',
        'urlFotoMedico': _url,
      });
      expect(resumen.urlFotoMedico, _url);

      final detalle = ConsultaClinica.desdeConsultaDetalleDto({
        'id': 5,
        'fecha': '2026-11-04',
        'medico': {
          'id': 7,
          'nombre': 'Marta',
          'apellido': 'Suárez',
          'urlFoto': _url,
        },
        'especialidad': {'id': 3, 'nombre': 'Cardiología'},
      });
      expect(detalle.urlFotoMedico, _url);
      expect(detalle.medico, 'Marta Suárez');
    });
  });

  group('repositorios', () {
    test('pacientes del turno del médico', () async {
      final repo = AgendaMedicaRepositoryHttp(
        _api(
          MockClient(
            (_) async => _json([
              {
                'reservaId': 73,
                'numeroEnTurno': 1,
                'nombrePaciente': 'Ana Pérez',
                'cedulaPaciente': '12345678',
                'estado': 'RESERVADO',
                'pacienteId': 90,
                'hora': '09:30:00',
                'urlFotoPaciente': _url,
              },
            ]),
          ),
        ),
      );
      final pacientes = await repo.pacientes(
        const TurnoSemanal(
          id: 51,
          medicoId: 7,
          diaSemana: 'LUNES',
          horaInicio: '09:00',
          horaFin: '12:00',
          estado: EstadoTurno.habilitado,
        ),
        DateTime(2026, 11, 16),
      );
      expect(pacientes.single.urlFotoPaciente, _url);
    });

    test('turnos para reservar: nombre y foto del médico', () async {
      final repo = ReservaRepoHttp(
        _api(
          MockClient((pedido) async {
            if (pedido.url.path == '/api/consultorios') {
              return _json({
                'contenido': [
                  {'id': 2, 'numero': 3, 'piso': 1, 'ubicacion': null},
                ],
                'totalElementos': 1,
              });
            }
            return _json({
              'contenido': [
                {
                  'id': 51,
                  'diaSemana': 'LUNES',
                  'horaInicio': '09:00:00',
                  'horaFin': '12:00:00',
                  'medicoId': 7,
                  'especialidadId': 3,
                  'consultorioId': 2,
                  'capacidadMaxima': 6,
                  'estado': 'HABILITADO',
                  'horasDisponibles': <Object?>[],
                  'nombreMedico': 'Marta Suárez',
                  'urlFotoMedico': _url,
                },
              ],
              'totalElementos': 1,
            });
          }),
        ),
      );
      final turno = (await repo.listarTurnosHabilitados()).single;
      expect(turno.nombreMedico, 'Marta Suárez');
      expect(turno.urlFotoMedico, _url);
    });

    test('reservas del paciente: nombre y foto del médico', () async {
      final repo = ReservaRepoHttp(
        _api(
          MockClient(
            (_) async => _json({
              'contenido': [
                {
                  'id': 9,
                  'estado': 'RESERVADO',
                  'fecha': '2026-11-16',
                  'hora': '09:30:00',
                  'numeroEnTurno': 1,
                  'turnoId': 51,
                  'medico': {
                    'id': 7,
                    'nombre': 'Marta',
                    'apellido': 'Suárez',
                    'urlFoto': _url,
                  },
                  'especialidad': {'id': 3, 'nombre': 'Cardiología'},
                },
              ],
              'totalElementos': 1,
            }),
          ),
        ),
      );
      final reserva = (await repo.obtenerReservasPaciente('42')).single;
      expect(reserva.nombreMedico, 'Marta Suárez');
      expect(reserva.urlFotoMedico, _url);
    });
  });
}
