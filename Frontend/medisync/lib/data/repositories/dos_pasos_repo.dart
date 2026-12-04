import '../services/api_client.dart';
import '../../l10n/idioma_app.dart';

/// Verificación en dos pasos por correo del usuario autenticado (cualquier
/// perfil). Activarla lleva dos pasos: contraseña → código por correo.
abstract interface class DosPasosRepo {
  /// GET /api/auth/dos-pasos → si está activa.
  Future<bool> estaActiva();

  /// POST /api/auth/dos-pasos/solicitar-activacion {password} (202): manda un
  /// código al correo y devuelve el correo parcialmente oculto.
  Future<String> solicitarActivacion({required String clave});

  /// POST /api/auth/dos-pasos/activar {codigo} (204).
  Future<void> activar({required String codigo});

  /// POST /api/auth/dos-pasos/desactivar {password} (204).
  Future<void> desactivar({required String clave});
}

class DosPasosRepoHttp implements DosPasosRepo {
  const DosPasosRepoHttp({required this.api});

  final ApiClient api;

  static const _ruta = '/api/auth/dos-pasos';

  @override
  Future<bool> estaActiva() async {
    final respuesta = await api.get(_ruta);
    return respuesta['activo'] == true;
  }

  @override
  Future<String> solicitarActivacion({required String clave}) async {
    final respuesta = await api.post(
      '$_ruta/solicitar-activacion',
      cuerpo: {'password': clave},
    );
    final correo = respuesta['correo'];
    return correo is String ? correo : textosActuales.datTuCorreo;
  }

  @override
  Future<void> activar({required String codigo}) async {
    await api.post('$_ruta/activar', cuerpo: {'codigo': codigo});
  }

  @override
  Future<void> desactivar({required String clave}) async {
    await api.post('$_ruta/desactivar', cuerpo: {'password': clave});
  }
}
