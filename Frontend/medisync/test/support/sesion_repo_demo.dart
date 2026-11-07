import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/sesion.dart';
import 'package:medisync/data/repositories/sesion_repo.dart';

/// SOLO pruebas visuales de la UI en M1–M2 (cero red, cero backend).
/// Simula fielmente las familias reales del backend (§8.3), dirigida por el
/// PREFIJO del correo ingresado:
///   error@…            → 401 credenciales incorrectas
///   error-bloqueo@…    → 403 cuenta sin activar
///   error-baja@…       → 403 cuenta dada de baja (RN-09)
///   falla-servicio@…   → 502 «Error en servicio externo»
/// otro correo válido  → 200 éxito (perfil y nombre derivan del PROPIO
///                       correo: nunca hardcodear usuarios del mockup — D-FE1)
class SesionRepoDemo implements SesionRepo {
  const SesionRepoDemo({this.milisegundosLatencia = 700});

  final int milisegundosLatencia;

  @override
  Future<Sesion> iniciarSesion({
    required String correo,
    required String clave,
  }) async {
    await Future<void>.delayed(Duration(milliseconds: milisegundosLatencia));
    final normalizado = correo.trim().toLowerCase();
    if (normalizado.startsWith('error-bloqueo@')) {
      throw const ErrorSesion(
        'La cuenta todavía no fue activada. Actívela desde el enlace enviado a su correo.',
        403,
      );
    }
    if (normalizado.startsWith('error-baja@')) {
      throw const ErrorSesion(
        'La cuenta fue dada de baja. Comuníquese con la institución.',
        403,
      );
    }
    if (normalizado.startsWith('falla-servicio@')) {
      throw const ErrorServidor(
        'No es posible iniciar sesión en este momento.',
        502,
      );
    }
    if (normalizado.startsWith('error@')) {
      throw const ErrorSesion(
        'El correo o la contraseña son incorrectos.',
        401,
      );
    }
    if (normalizado.isEmpty || clave.isEmpty) {
      throw const ErrorDatosInvalidos(
        'El correo y la contraseña son obligatorios.',
        400,
      );
    }
    return Sesion(
      tokenAcceso: 'token-demo-no-real',
      tokenRefresco: null,
      usuarioId: 'demo-0000-0000',
      correo: normalizado,
      nombreCompleto: normalizado.split('@').first, // demo: derivado del correo
      perfil: _perfilDelCorreo(normalizado),
    );
  }

  Perfil _perfilDelCorreo(String correo) {
    for (final perfil in Perfil.values) {
      if (correo.startsWith(perfil.name.toLowerCase())) return perfil;
    }
    return Perfil.PACIENTE; // demo: todo correo no etiquetado es paciente
  }

  @override
  Future<void> cerrarSesion() async {}
}
