// CU 2.2 web — la cascada lee la agenda en LOTE (E2): elegir especialidad
// hace UNA sola lectura con todos sus turnos y el orden de médicos se calcula
// sobre el conjunto completo, sin importar en qué orden (o página de E1)
// llegaron los turnos.
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/reserva_repo.dart';
import 'package:medisync/domain/models/catalogo_reserva.dart';
import 'package:medisync/domain/models/disponibilidad.dart';
import 'package:medisync/domain/models/filtro_historial.dart';
import 'package:medisync/domain/models/reserva.dart';
import 'package:medisync/domain/models/turno.dart';
import 'package:medisync/ui/paciente/reservar_orden/reservar_orden_view_model.dart';

TurnoReservable _turno(
  int id, {
  required int medicoId,
  int especialidadId = 4,
}) => TurnoReservable(
  id: id,
  medicoId: medicoId,
  especialidadId: especialidadId,
  consultorioId: 3,
  diaSemana: DiaSemana.LUNES,
  horaInicio: '09:00:00',
  horaFin: '12:00:00',
  estado: EstadoTurno.HABILITADO,
  capacidadMaxima: 6,
  nombreMedico: 'Médico $medicoId',
);

List<DiaDisponible> _agenda(int turnoId, DateTime fecha, String hora) => [
  DiaDisponible(
    fecha: fecha,
    grupos: [
      GrupoHorarios(
        consultorio: null,
        consultorioId: 3,
        horarios: [
          HorarioDisponible(
            turnoId: turnoId,
            fecha: fecha,
            hora: hora,
            numero: 1,
          ),
        ],
      ),
    ],
    total: 1,
  ),
];

/// Repo guionado: turnos en un orden dado (como llegan por id desde E1) y
/// agendas fijas; registra cada lectura del lote.
class _RepoGuionado implements ReservaRepo {
  _RepoGuionado(this.turnos, this.agendas);

  final List<TurnoReservable> turnos;
  final Map<int, List<DiaDisponible>> agendas;
  final lotes = <List<int>>[];
  int llamadasHorarios = 0;

  @override
  Future<CatalogoReserva> cargarCatalogo() async => const CatalogoReserva(
    especialidades: [
      ReferenciaEspecialidad(id: 4, nombre: 'Cardiología', requierePase: false),
    ],
    consultorios: [ReferenciaConsultorio(id: 3, nombre: 'Consultorio 3')],
  );

  @override
  Future<List<TurnoReservable>> listarTurnosHabilitados() async => turnos;

  @override
  Future<Map<int, List<DiaDisponible>>> agendasDeTurnos(
    List<TurnoReservable> turnos, {
    DateTime? desde,
    DateTime? hasta,
  }) async {
    lotes.add([for (final turno in turnos) turno.id]);
    return {
      for (final turno in turnos) turno.id: agendas[turno.id] ?? const [],
    };
  }

  @override
  Future<List<DiaDisponible>> horariosDeTurno(TurnoReservable turno) async {
    llamadasHorarios++;
    return agendas[turno.id] ?? const [];
  }

  @override
  Future<Reserva> confirmarReserva({
    required int turnoId,
    required DateTime fecha,
    required String hora,
  }) => throw UnimplementedError();

  @override
  Future<DatosPacienteReserva?> datosDelPaciente() async => null;

  @override
  Future<List<Reserva>> obtenerReservasPaciente(String pacienteId) async =>
      const [];

  @override
  Future<List<Reserva>> historialReservasPaciente(
    String pacienteId, {
    FiltroHistorialReservas? filtros,
  }) async => const [];

  @override
  Future<void> cancelarReserva(
    String pacienteId, {
    required int reservaId,
  }) async {}
}

void main() {
  final lunes = DateTime(2026, 11, 16);
  final lunesSiguiente = DateTime(2026, 11, 23);

  test('elegir especialidad: UNA lectura de agenda con todos sus turnos y '
      'cero lecturas por turno', () async {
    final repo = _RepoGuionado(
      [
        _turno(1, medicoId: 10),
        _turno(2, medicoId: 10),
        _turno(3, medicoId: 20),
        _turno(9, medicoId: 30, especialidadId: 5), // otra especialidad
      ],
      {1: _agenda(1, lunes, '09:00')},
    );
    final vm = ReservarOrdenViewModel(repo);
    await vm.cargar();

    await vm.seleccionarEspecialidad(4);

    expect(repo.lotes, [
      [1, 2, 3],
    ]);
    expect(repo.llamadasHorarios, 0);
  });

  test('el orden por próximo disponible usa el conjunto completo: el turno '
      'que llega último puede ir primero, y el médico sin agenda va al final '
      'sin desaparecer', () async {
    final repo = _RepoGuionado(
      [
        _turno(1, medicoId: 10), // próximo: lunes siguiente
        _turno(2, medicoId: 20), // sin agenda
        _turno(
          150,
          medicoId: 30,
        ), // llega «en la última página», pero es el más temprano
      ],
      {
        1: _agenda(1, lunesSiguiente, '09:00'),
        150: _agenda(150, lunes, '10:00'),
      },
    );
    final vm = ReservarOrdenViewModel(repo);
    await vm.cargar();

    await vm.seleccionarEspecialidad(4);

    expect(vm.medicos.map((m) => m.medicoId), [30, 10, 20]);
    expect(vm.medicos.last.proximo, isNull);
  });

  test('volver a una especialidad ya calculada no repite la lectura', () async {
    final repo = _RepoGuionado(
      [_turno(1, medicoId: 10), _turno(9, medicoId: 30, especialidadId: 5)],
      {1: _agenda(1, lunes, '09:00')},
    );
    final vm = ReservarOrdenViewModel(repo);
    await vm.cargar();

    await vm.seleccionarEspecialidad(4);
    await vm.seleccionarEspecialidad(5);
    await vm.seleccionarEspecialidad(4);

    expect(repo.lotes, [
      [1],
      [9],
    ]);
  });
}
