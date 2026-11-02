import 'package:flutter/foundation.dart';

import '../../../../data/repositories/datos_demo_disponibilidad.dart';
import '../../../../data/repositories/datos_demo_paciente.dart';
import '../../../../data/repositories/reserva_repo.dart';
import '../../../../data/repositories/reserva_repo_mock.dart';
import '../../../../data/services/api_error.dart';
import '../../../../domain/models/disponibilidad.dart';
import '../../../../domain/models/reserva_paciente.dart';
import 'textos_reserva_orden.dart';

/// Máquina de estados del wizard «Reservar Orden» móvil (plan móvil 2 §5,
/// réplica de la del brief web CU 2.2):
///
/// ```
/// cargandoDisponibilidad → listo (sin selección)
///      │ elegir especialidad médica → horario ↘ resets en cascada
///      │ enviar (enviando) → éxito: devuelve la reserva
///      └ enviar → ApiError → error (banner + invalidez y recarga)
/// ```
///
/// - Repositorio de CREACIÓN por constructor con mock default (punto único
///   de swap §5: `ReservaRepoMock()` → `ReservaRepoHttp(...)` en la fase de
///   conexión); los errores del contrato llegan ya tipados (`ApiError`) con
///   el `mensajeDeBackend` para el banner (RNF-09).
/// - Agenda derivada (`DisponibilidadDemo`): el wiring del app le pasa la
///   ocupación VIVA del mock compartido (`ocupadasViva`, revisión F1) para
///   que re-render post-alta/409 y re-entrada no ofrezcan slots tomados; el
///   standalone default usa las semillas. En la fase de conexión pasará a
///   los listados del backend junto al repo, sin cambiar esta máquina.
/// - El paciente es el de la sesión demo hasta CU 1.1 (id demo, como el
///   portal); pasa por constructor y al repo tal cual.
class ReservarOrdenMovilViewModel extends ChangeNotifier {
  ReservarOrdenMovilViewModel({
    ReservaRepo? repositorio,
    DisponibilidadDemo? disponibilidad,
    this.pacienteId = pacienteDemoId,
  }) : _repositorio = repositorio ?? ReservaRepoMock(),
       _disponibilidad = disponibilidad ?? DisponibilidadDemo();

  final ReservaRepo _repositorio;
  final DisponibilidadDemo _disponibilidad;

  /// Paciente dueño de la reserva (sesión demo del plan 0/M1).
  final String pacienteId;

  bool _cargandoDisponibilidad = true;
  bool _enviando = false;
  String? _mensajeError;
  List<String> _especialidades = const [];
  String? _especialidad;
  List<MedicoAgenda> _medicos = const [];
  MedicoAgenda? _medico;
  List<DiaAgenda> _dias = const [];
  HorarioDisponible? _horario;
  bool _disposed = false;

  void _notificar() {
    if (!_disposed) notifyListeners();
  }

  // ─── Estados (§5) ─────────────────────────────────────────────────────────

  /// true durante la carga de horarios (recarga también tras un error).
  bool get cargandoDisponibilidad => _cargandoDisponibilidad;

  /// true cuando el catálogo y la agenda están servidos.
  bool get listo => !_cargandoDisponibilidad;

  /// true mientras viaja el «POST» demo (botón deshabilitado: doble envío).
  bool get enviando => _enviando;

  /// Texto del banner de error (null: banner oculto).
  String? get mensajeError => _mensajeError;

  // ─── Datos de la selección en cascada ─────────────────────────────────────

  /// Especialidades con turnos (derivadas, NO del catálogo del mockup).
  List<String> get especialidades => _especialidades;

  String? get especialidad => _especialidad;

  /// Médicos de la especialidad, ordenados por próximo disponible.
  List<MedicoAgenda> get medicos => _medicos;

  MedicoAgenda? get medico => _medico;

  /// Fechas con horas del médico elegido (vacío: sin disponibilidad).
  List<DiaAgenda> get dias => _dias;

  HorarioDisponible? get horario => _horario;

  /// Selección completa: con horario elegido basta (cascada garantiza que
  /// hay especialidad y médico previos).
  bool get seleccionCompleta => _horario != null;

  /// Texto del error de envío sin selección (texto exacto del mockup;
  /// vive centralizado en `TextosReservaOrden`, alias por compat. de tests).
  static const mensajeSinSeleccion = TextosReservaOrden.mensajeSinSeleccion;

  /// Carga inicial del catálogo (especialidades). En el modo demo es
  /// instantáneo; el estado `cargandoDisponibilidad` queda gobernado
  /// también por la fase HTTP (plan §5).
  Future<void> cargar() async {
    _cargandoDisponibilidad = true;
    _notificar();
    _especialidades = _disponibilidad.especialidades();
    _cargandoDisponibilidad = false;
    _notificar();
  }

  /// Paso 1 de la cascada: provee los médicos de la especialidad Y LIMPIA
  /// médico y horario elegidos (reset en cascada del mockup).
  void elegirEspecialidad(String especialidad) {
    _especialidad = especialidad;
    _medico = null;
    _horario = null;
    _dias = const [];
    _medicos = _disponibilidad.medicosDe(especialidad);
    _mensajeError = null;
    _notificar();
  }

  /// Paso 2: elige el médico, limpia el horario (cascada) y sirve las
  /// fechas (`cargandoDisponibilidad` disponible sobre el epsilon de la
  /// recarga, como en la fase HTTP).
  void elegirMedico(MedicoAgenda medico) {
    _medico = medico;
    _horario = null;
    _mensajeError = null;
    _recargarHorarios();
  }

  /// Paso 3: elige el horario; cualquier error previo desaparece.
  void elegirHorario(HorarioDisponible horario) {
    _horario = horario;
    _mensajeError = null;
    _notificar();
  }

  /// Recree las fechas del médico elegido (elección del médico e
  /// INVALIDACIÓN tras error 409: re-render como el mockup `renderFechas`).
  void _recargarHorarios() {
    final medico = _medico;
    if (medico == null) return;
    _cargandoDisponibilidad = true;
    _notificar();
    _dias = _disponibilidad.diasDeMedico(medico);
    _cargandoDisponibilidad = false;
    _notificar();
  }

  /// Confirma la reserva (equivalente al `submit` del mockup).
  ///
  /// - Sin selección: `mensajeError` = [mensajeSinSeleccion] y NO va al repo.
  /// - Con selección y `enviando` ya en curso: NO reenvía (protección de
  ///   doble envío) y devuelve null.
  /// - `ErrorNoEncontrado`/`ErrorConflicto` del contrato: `mensajeError` =
  ///   `mensajeDeBackend` (RNF-09), horario limpio y fechas re-renderizadas
  ///   para reflejar el estado post-409/404; devuelve null.
  /// - Éxito: devuelve la `ReservaPaciente` creada (la pantalla navega con
  ///   ella a la confirmación, plan §2.5).
  Future<ReservaPaciente?> confirmarReserva() async {
    if (_enviando) return null;
    if (!seleccionCompleta) {
      _mensajeError = mensajeSinSeleccion;
      _notificar();
      return null;
    }
    _enviando = true;
    _mensajeError = null;
    _notificar();
    try {
      final reserva = await _repositorio.reservarHorario(
        pacienteId: pacienteId,
        horario: _horario!,
      );
      return reserva;
    } on ApiError catch (error) {
      // El horario elegido pudo dejar de valer (ocupado/agotado/404): se
      // descarta y la agenda se re-renderiza, igual que `renderFechas` del
      // mockup después de un 409.
      _mensajeError = error.mensajeDeBackend;
      _horario = null;
      _recargarHorarios();
      return null;
    } finally {
      _enviando = false;
      _notificar();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
