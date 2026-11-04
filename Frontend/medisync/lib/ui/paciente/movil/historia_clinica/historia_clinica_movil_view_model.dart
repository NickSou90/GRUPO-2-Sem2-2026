import 'package:flutter/foundation.dart';

import '../../../../data/repositories/consultas_repo.dart';
import '../../../../data/repositories/consultas_repo_mock.dart';
import '../../../../data/repositories/datos_demo_paciente.dart';
import '../../../../domain/models/consulta_clinica.dart';

/// Estado del ViewModel de la Historia Clínica móvil (RF-12/RF-13, plan
/// móvil 3 §5): máquina de estados `cargando / listo / error(banner)`.
///
/// - `ConsultasRepo` por constructor con mock como default — la vista monta
///   `HistoriaClinicaMovilView(repositorio: null)` y aquí cae a
///   `ConsultasRepoMock()` — punto ÚNICO de swap a repo HTTP en la fase de
///   conexión.
/// - Consultas: de la más reciente a la más antigua (orden del repo).
/// - Notificación de "nueva consulta registrada": al cargar, el VM marca
///   leídas UNA sola vez por SESIÓN (bandera estática del mock, que
///   sobrevive a los remontajes de la vista); el mensaje obtenido alimenta
///   a [AlertaNuevaConsulta].
/// - Paciente: id demo (`pacienteDemoId`) como en el plan móvil 0; la
///   sesión real (CU 1.1) lo pasará por constructor.
/// - [error]: banner con reintentar que se muestra ENCIMA del contenido
///   — NO reemplaza la lista (contrato de la vista, revisión del plan 3).
class HistoriaClinicaMovilViewModel extends ChangeNotifier {
  HistoriaClinicaMovilViewModel({
    ConsultasRepo? repositorio,
    this._pacienteId = pacienteDemoId,
  }) : _repositorio =
       repositorio ??
       ConsultasRepoMock(); // TODO(RF-12): swap HTTP → GET /api/historia-clinica/mia (ConsultaResumenDTO trae nombres+diagnóstico del backend; detalle RF-13 por /api/consultas/{id} — planes/plan-movil-6-rf10-historial-en-tab-historia.md §8.2)

  final ConsultasRepo _repositorio;
  final String _pacienteId;

  bool _cargando = true;
  List<ConsultaClinica> _consultas = const [];
  String? _mensajeAlerta;
  String? _error;
  bool _disposed = false;

  /// true mientras no respondió el repo (mock: casi instantáneo).
  bool get cargando => _cargando;

  /// Consultas realizadas del paciente, más reciente primero.
  List<ConsultaClinica> get consultas => List.unmodifiable(_consultas);

  /// Mensaje de la alerta de "nueva consulta registrada": no null solo en
  /// la primera carga de esta sesión (mock: una vez por instancia).
  String? get mensajeAlerta => _mensajeAlerta;

  /// Mensaje de error del banner (null = estado listo).
  String? get error => _error;

  /// Avisa solo si el VM sigue vivo: la carga puede resolver después de un
  /// dispose() (con repo HTTP el Future puede terminar tarde), igual que
  /// en el ViewModel del portal del plan móvil 0.
  void _notificar() {
    if (!_disposed) notifyListeners();
  }

  /// Carga única del listado + marcado de la notificación leída (una vez).
  Future<void> cargar() async {
    _cargando = true;
    _error = null;
    _notificar();
    try {
      _consultas = await _repositorio.obtenerConsultasPaciente(_pacienteId);
      // Marcado una sola vez: null cuando ya no queda nada sin leer. El
      // mensaje YA capturado se conserva al reintentar (solo se asigna si
      // el campo está vacío): una re-carga no borra la alerta mostrada.
      _mensajeAlerta ??= await _repositorio.marcarNotificacionLeida(
        _pacienteId,
      );
    } catch (_) {
      // Estado error(banner): la lista queda como estaba (con datos de la
      // carga anterior, si hubo). Con el mock nunca ocurre; con HTTP sí.
      _error =
          'No pudimos cargar tus consultas. Revisá tu conexión e '
          'intentá de nuevo.';
    }
    _cargando = false;
    _notificar();
  }

  /// Reintento del banner de error (mismo flujo de carga).
  Future<void> reintentar() => cargar();

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
