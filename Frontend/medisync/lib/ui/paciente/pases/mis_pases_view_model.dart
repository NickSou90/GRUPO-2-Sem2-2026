import 'package:flutter/foundation.dart';

import '../../../data/repositories/pase_repo.dart';
import '../../../data/services/api_error.dart';
import '../../../domain/models/pase_paciente.dart';
import '../../../l10n/idioma_app.dart';

/// Pases del paciente: los usa la pantalla «Mis pases» (web y móvil) y el
/// aviso de pase del wizard de reserva.
///
/// [pases] es null mientras no se pudieron leer (cargando o error): el aviso
/// del wizard lo trata como «sin datos» en lugar de afirmar que no hay pase.
class MisPasesViewModel extends ChangeNotifier {
  MisPasesViewModel(this._repositorio);

  final PasesPacienteRepo _repositorio;

  List<PasePaciente>? _pases;
  bool _cargando = false;
  String? _error;
  bool _disposed = false;

  List<PasePaciente>? get pases => _pases;
  bool get cargando => _cargando;
  String? get error => _error;

  static String get textoErrorGenerico => textosActuales.pacErrorCargarPases;

  Future<void> cargar() async {
    _cargando = true;
    _error = null;
    _notificar();
    try {
      _pases = List.unmodifiable(await _repositorio.listarMisPases());
    } on ApiError catch (error) {
      _error = error.mensajeDeBackend;
    } on FormatException {
      _error = textoErrorGenerico;
    }
    _cargando = false;
    _notificar();
  }

  void _notificar() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
