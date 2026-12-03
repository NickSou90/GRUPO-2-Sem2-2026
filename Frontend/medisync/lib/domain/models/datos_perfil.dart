import 'package:flutter/foundation.dart';

import '../../l10n/idioma_app.dart';

/// Género — espejo del enum `Genero` del backend (`model/Genero.java`).
/// Los nombres viajan tal cual en el JSON: NO se renombran.
enum Genero {
  MASCULINO, // ignore: constant_identifier_names
  FEMENINO, // ignore: constant_identifier_names
  OTRO; // ignore: constant_identifier_names

  /// Nombre para mostrar, en el idioma en uso.
  String get texto => switch (this) {
    MASCULINO => textosActuales.generoMasculino,
    FEMENINO => textosActuales.generoFemenino,
    OTRO => textosActuales.generoOtro,
  };

  /// `null` si el valor falta o no se reconoce (el dato es opcional).
  static Genero? desdeNombre(Object? valor) {
    if (valor is! String) return null;
    final limpio = valor.trim().toUpperCase();
    for (final genero in Genero.values) {
      if (genero.name == limpio) return genero;
    }
    return null;
  }
}

/// RF-05 — datos del perfil propio, espejo del record `PerfilDTO` del
/// backend, incluida la preferencia de correo de los pacientes.
///
/// [telefono], [domicilio], [genero] y [notificacionesEmail] son editables.
@immutable
class DatosPerfil {
  const DatosPerfil({
    required this.nombre,
    required this.apellido,
    required this.email,
    this.telefono,
    this.domicilio,
    this.genero,
    this.notificacionesEmail,
  });

  /// Largos de las columnas del backend (`UsuarioService`).
  static const largoMaximoTelefono = 30;
  static const largoMaximoDomicilio = 255;

  final String nombre;
  final String apellido;
  final String email;
  final String? telefono;
  final String? domicilio;
  final Genero? genero;

  /// Preferencia de correo; `null` si no aplica o el servidor no la informa.
  final bool? notificacionesEmail;

  /// Lanza `ArgumentError` si faltan los datos esenciales; el repo lo
  /// traduce a `ApiError` (la UI nunca ve `ArgumentError`).
  factory DatosPerfil.desdeJson(Map<String, Object?> json) {
    String texto(String clave) {
      final valor = json[clave];
      if (valor is! String) {
        throw ArgumentError('El perfil del servidor no tiene «$clave».');
      }
      return valor;
    }

    String? opcional(String clave) {
      final valor = json[clave];
      return valor is String ? valor : null;
    }

    final notificacionesEmail = json['notificacionesEmail'];
    if (notificacionesEmail != null && notificacionesEmail is! bool) {
      throw ArgumentError('La preferencia de correo del perfil no es válida.');
    }

    return DatosPerfil(
      nombre: texto('nombre'),
      apellido: texto('apellido'),
      email: texto('email'),
      telefono: opcional('telefono'),
      domicilio: opcional('domicilio'),
      genero: Genero.desdeNombre(json['genero']),
      notificacionesEmail: notificacionesEmail as bool?,
    );
  }
}
