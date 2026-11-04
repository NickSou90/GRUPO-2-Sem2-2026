import 'package:flutter/foundation.dart';

/// Perfiles del sistema — espejo del enum `Perfil` del backend
/// (`model/Perfil.java`). Nombres congelados por el contrato con el
/// backend: NO se renombran.
enum Perfil {
  PACIENTE, // ignore: constant_identifier_names
  MEDICO, // ignore: constant_identifier_names
  FUNCIONARIO, // ignore: constant_identifier_names
  ADMINISTRADOR; // ignore: constant_identifier_names

  /// Parse tolerante del string del backend (`"PACIENTE"`): recorte + mayúsculas.
  /// Falla fuerte con `ArgumentError` si el servidor manda algo desconocido;
  /// el repo lo traduce a `ApiError` (la UI nunca ve `ArgumentError`).
  static Perfil desdeNombre(String nombre) {
    final limpio = nombre.trim().toUpperCase();
    for (final perfil in Perfil.values) {
      if (perfil.name == limpio) return perfil;
    }
    throw ArgumentError('El servidor devolvió un perfil desconocido.');
  }
}

/// Sesión iniciada — espejo del record `SesionDTO` del backend:
/// `{ accessToken, refreshToken, usuarioId, email, nombreCompleto, perfil }`.
@immutable
class Sesion {
  const Sesion({
    required this.tokenAcceso,
    required this.tokenRefresco,
    required this.usuarioId,
    required this.correo,
    required this.nombreCompleto,
    required this.perfil,
  });

  /// JWT de Supabase: Bearer de TODAS las llamadas autenticadas del app.
  final String tokenAcceso;

  /// Hoy puede venir `null`; el ciclo 401 → refresh queda para la etapa de
  /// sesión real (brief backend §validarSesion, nota de D-FE4 del §10).
  final String? tokenRefresco;

  final String usuarioId;
  final String correo;

  /// Si el backend no lo envía, se respalda con el correo (jamás se muestra `null`).
  final String nombreCompleto;
  final Perfil perfil;

  /// Parser del JSON de `SesionDTO`. Falla con `ArgumentError` si faltan
  /// claves esenciales o si el perfil es desconocido.
  static Sesion desdeJson(Map<String, Object?> json) {
    String? campo(String clave) => json[clave] as String?;
    final tokenAcceso = campo('accessToken');
    final usuarioId = campo('usuarioId');
    final correo = campo('email');
    final perfilNombre = campo('perfil');
    if (tokenAcceso == null ||
        usuarioId == null ||
        correo == null ||
        perfilNombre == null) {
      throw ArgumentError('La respuesta del servidor no es una sesión válida.');
    }
    return Sesion(
      tokenAcceso: tokenAcceso,
      tokenRefresco: campo('refreshToken'),
      usuarioId: usuarioId,
      correo: correo,
      nombreCompleto: campo('nombreCompleto') ?? correo,
      perfil: Perfil.desdeNombre(perfilNombre),
    );
  }
}
