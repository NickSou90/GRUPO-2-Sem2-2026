import '../services/api_client.dart';
import '../services/api_error.dart';
import '../../domain/models/sesion.dart';
import '../../ui/paciente/movil/plataforma_cliente.dart';
import 'sesion_repo.dart';
import '../../l10n/idioma_app.dart';

/// Implementación real: POST /api/auth/login — ruta PÚBLICA
/// (`permitAll` en WebSecurityConfig): sin header `Authorization`, sin
/// exigir token; body con las claves EXACTAS de `LoginRequest`.
///
/// Desde la app móvil manda `X-Canal: MOVIL`; la web no lo manda (el backend
/// asume WEB). El backend lo usa para el Flujo Alt. D (perfiles internos
/// desde la app) y para la estadística de uso de canales del administrador.
class SesionRepoHttp implements SesionRepo {
  // Firmas CONGELADAS (§6.3): parámetro público `api:` — un formal
  // inicializador `this._api` no existe para named (los named no admiten
  // identificadores privados), por eso se ignora el lint acá.
  // ignore_for_file: prefer_initializing_formals
  SesionRepoHttp({required ApiClient api, bool clienteMovil = esClienteMovil})
    : _api = api,
      _clienteMovil = clienteMovil;

  final ApiClient _api;
  final bool _clienteMovil;

  @override
  Future<Sesion> iniciarSesion({
    required String correo,
    required String clave,
    String? codigo,
  }) async {
    final respuesta = await _api.post(
      '/api/auth/login',
      sinToken: true,
      encabezados: _clienteMovil ? const {'X-Canal': 'MOVIL'} : null,
      cuerpo: {'email': correo, 'password': clave, 'codigo': ?codigo},
    );
    // 202 de la verificación en dos pasos: el código salió por correo.
    if (respuesta['requiereCodigo'] == true) {
      final correoDestino = respuesta['correo'];
      throw CodigoVerificacionRequerido(
        correoDestino is String ? correoDestino : textosActuales.datTuCorreo,
      );
    }
    try {
      return Sesion.desdeJson(respuesta);
    } on ArgumentError {
      // SesionDTO malformado / perfil desconocido: la UI no lo ve tal cual.
      throw const ErrorServidor(
        'La respuesta del servidor no es una sesión válida.',
      );
    }
    // Lo demás (401/403/400/409/5xx/transporte) sube tal cual como `ApiError`:
    // el ViewModel pega su `mensajeDeBackend` al banner (§6.5, §8.3).
  }

  @override
  Future<void> cerrarSesion() async {
    await _api.post('/api/auth/logout');
  }
}
