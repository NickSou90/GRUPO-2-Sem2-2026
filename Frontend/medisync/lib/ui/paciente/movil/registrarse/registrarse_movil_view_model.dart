import 'package:flutter/foundation.dart';

import '../../../../data/repositories/registro_repo.dart';
import '../../../../data/repositories/registro_repo_mock.dart';
import '../../../../data/services/api_error.dart';
import '../../../../domain/models/sesion.dart';
import 'textos_registrarse_movil.dart';

enum EstadoRegistrarse { inactivo, enviando, exito, error }

/// CU 2.1 — ViewModel de la pantalla "Registrarse" móvil (plan móvil 1, §5).
/// Mismo patrón obligatorio que `IniciarSesionViewModel` (F3): validación
/// preventiva → estado `enviando` → delegar en el repo → banner con el
/// mensaje en español del repo / cartel de éxito.
///
/// Las validaciones de NEGOCIO (7-8 dígitos del padrón, regex del correo,
/// duplicados) viven SIEMPRE en el repo (mock 1:1 con `usuarios.js`); acá se
/// valida PREVENTIVAMENTE solo lo local: los 3 campos completos, con el
/// mensaje EXACTO del mockup F1 ("Por favor completá todos los campos
/// obligatorios."). La cédula lleva máscara ligera: se normaliza quita
/// `.`/`-`/espacios ANTES de decidir que está vacía.
///
/// Este VM no importa `data/services`: el éxito expone `Sesion` y quien
/// decida guardarla (la vista con `SesionActual`, o el caller) lo hace
/// fuera — mismo corte que `IniciarSesionViewModel`.
class RegistrarseMovilViewModel extends ChangeNotifier {
  RegistrarseMovilViewModel({this.repositorio = const RegistroRepoMock()});

  /// M2: mock por defecto (cero red). Fase de conexión: la vista inyecta
  /// `RegistroRepoHttp` — una línea, las vistas no cambian (§7).
  final RegistroRepo repositorio;

  EstadoRegistrarse _estado = EstadoRegistrarse.inactivo;
  String? _banner; // mensaje EN ESPAÑOL, listo para el banner de error
  Sesion? _sesion; // no-null tras el éxito → la vista la guarda y navega
  bool _disposed = false;

  EstadoRegistrarse get estado => _estado;
  bool get enviando => _estado == EstadoRegistrarse.enviando;
  String? get banner => _banner;
  Sesion? get sesion => _sesion;

  /// Avisa a los oyentes solo si el VM sigue vivo: `registrar()` puede
  /// resolver después de un `dispose()` (la vista se descarta con el registro
  /// en vuelo y el `Future` del repo termina tarde) y `notifyListeners`
  /// post-dispose crashea con "A ChangeNotifier was used after being
  /// disposed". Mismo patrón que `InicioPacienteMovilViewModel`.
  void _notificar() {
    if (!_disposed) notifyListeners();
  }

  /// El mock esconde la alerta de error apenas hay interacción nueva
  /// (`onChanged` de los campos); mismo comportamiento que el login.
  void descartarBanner() {
    if (_banner == null) return;
    _banner = null;
    if (_estado == EstadoRegistrarse.error) {
      _estado = EstadoRegistrarse.inactivo;
    }
    _notificar();
  }

  Future<void> registrar({
    required String cedula,
    required String correo,
    required String contrasenia,
  }) async {
    // ---- 1. Validación preventiva (ni un byte al repo, mensaje del mock) --
    // Máscara ligera: la cédula se normaliza (sin `.`/`-`/espacios) antes de
    // decidir que está vacía, igual que el mock antes de validar formato.
    final cedulaNormalizada = _cedulaSinMascara(cedula);
    if (cedulaNormalizada.isEmpty ||
        correo.trim().isEmpty ||
        contrasenia.isEmpty) {
      _banner = TextosRegistrarseMovil.bannerCamposObligatorios;
      _estado = EstadoRegistrarse.error;
      _notificar();
      return;
    }
    // ---- 2. Estado enviando (botón deshabilitado + spinner) ---------------
    // Higiene B2: si el VM se reusa tras un éxito previo, la sesión vieja
    // muere acá — la vista solo debe actuar ante la sesión NUEVA.
    _estado = EstadoRegistrarse.enviando;
    _banner = null;
    _sesion = null;
    _notificar();
    // ---- 3. Llamada al repositorio (las 4 validaciones demo viven acá) ----
    try {
      _sesion = await repositorio.registrarPaciente(
        cedula: cedula,
        email: correo,
        password: contrasenia,
      );
      // ---- 4. Éxito (§8.2): la vista guarda en SesionActual y redirige
      _estado = EstadoRegistrarse.exito;
    } on ApiError catch (error) {
      // ---- 5. Falla (§8.3): banner con el mensaje EXACTO en español del repo
      _banner = error.mensajeDeBackend;
      _estado = EstadoRegistrarse.error;
    } finally {
      _notificar();
    }
  }

  /// Máscara ligera de la cédula: solo quita `.`/`-`/espacios (port de
  /// `usuarios.js.normalizarCedula`); el FORMATO lo valida el repo.
  String _cedulaSinMascara(String cedula) =>
      cedula.replaceAll(RegExp(r'[.\-\s]'), '');

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
