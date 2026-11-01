import 'package:flutter/foundation.dart';

import '../../../../data/repositories/datos_demo_paciente.dart';
import '../../../../data/repositories/reserva_repo.dart';
import '../../../../data/repositories/reserva_repo_mock.dart';
import '../../../../domain/models/anuncio.dart';
import '../../../../domain/models/reserva_paciente.dart';
import '../../../compartidas/novedades/novedades_view_model.dart';

/// Estado del portal móvil del paciente (plan móvil 0 §5.4/§5.6).
///
/// - Reservas: `ReservaRepo` por constructor con mock como default —
///   `repositorio: widget.repositorio ?? ReservaRepoMock()` en la vista —
///   punto ÚNICO de swap a repo HTTP en la fase de conexión.
/// - Novedades: reusa el `NovedadesViewModel` COMPARTIDO de la app (no hay
///   repo nuevo de novedades). Con el modelo vacío (arranque mock, antes de
///   que gestión de avisos cargue datos) cae a las semillas demo de
///   `datos_demo_paciente.dart`; queda sincronizado con los cambios del
///   modelo vía listener.
/// - Paciente: id demo (`pacienteDemoId`) hasta que la sesión real (CU 1.1)
///   llegue con el plan 1; el VM lo recibe por constructor.
class InicioPacienteMovilViewModel extends ChangeNotifier {
  InicioPacienteMovilViewModel({
    ReservaRepo? repositorio,
    NovedadesViewModel? novedades,
    this._pacienteId = pacienteDemoId,
  }) : _repositorio = repositorio ?? ReservaRepoMock(),
       _modeloNovedades = novedades {
    _modeloNovedades?.addListener(_alCambiarNovedades);
  }

  final ReservaRepo _repositorio;
  final NovedadesViewModel? _modeloNovedades;
  final String _pacienteId;

  bool _cargando = true;
  List<ReservaPaciente> _reservas = const [];
  bool _disposed = false;

  /// true mientras no respondió el repo (mock: casi instantáneo).
  bool get cargando => _cargando;

  /// Reservas confirmadas a futuro del paciente, asc por fecha.
  List<ReservaPaciente> get reservas => List.unmodifiable(_reservas);

  /// La consulta más próxima (nada si no hay reservas a futuro).
  ReservaPaciente? get proximaConsulta =>
      _reservas.isEmpty ? null : _reservas.first;

  /// Las 2 novedades más recientes del modelo compartido; con el modelo
  /// vacío usa las semillas demo para que el portal muestre contenido.
  List<Anuncio> get novedadesRecientes {
    final delModelo = _modeloNovedades?.novedades ?? const <Anuncio>[];
    final origen = delModelo.isNotEmpty ? delModelo : novedadesDemo;
    final ordenadas =
        [...origen]..sort((a, b) {
          // más reciente primero; empate: id mayor primero (lo último creado).
          final porFecha = b.fechaPublicacion.compareTo(a.fechaPublicacion);
          return porFecha != 0 ? porFecha : b.id.compareTo(a.id);
        });
    return List.unmodifiable(ordenadas.take(2));
  }

  /// Avisa a los oyentes solo si el VM sigue vivo: la carga puede resolver
  /// después de un `dispose()` (cuando el repo pase a HTTP, plan 2, el
  /// `Future` puede terminar tarde) y `notifyListeners` post-dispose
  /// crashea con "A ChangeNotifier was used after being disposed".
  void _notificar() {
    if (!_disposed) notifyListeners();
  }

  /// Carga única del portal (plan 2 extenderá con creaciones del CU 2.2).
  Future<void> cargar() async {
    _cargando = true;
    _notificar();
    _reservas = await _repositorio.obtenerReservasPaciente(_pacienteId);
    _cargando = false;
    _notificar();
  }

  void _alCambiarNovedades() => _notificar();

  @override
  void dispose() {
    _disposed = true;
    _modeloNovedades?.removeListener(_alCambiarNovedades);
    super.dispose();
  }
}
