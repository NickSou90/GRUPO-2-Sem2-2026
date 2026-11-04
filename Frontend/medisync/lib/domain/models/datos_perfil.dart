import 'package:flutter/foundation.dart';

/// Género — espejo del enum `Genero` del backend (`model/Genero.java`).
/// Los nombres viajan tal cual en el JSON: NO se renombran.
enum Genero {
  MASCULINO('Masculino'), // ignore: constant_identifier_names
  FEMENINO('Femenino'), // ignore: constant_identifier_names
  OTRO('Otro'); // ignore: constant_identifier_names

  const Genero(this.texto);
  final String texto;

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
/// backend: `{ nombre, apellido, email, telefono, domicilio, genero }`.
/// Solo [telefono], [domicilio] y [genero] son editables.
@immutable
class DatosPerfil {
  const DatosPerfil({
    required this.nombre,
    required this.apellido,
    required this.email,
    this.telefono,
    this.domicilio,
    this.genero,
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

    return DatosPerfil(
      nombre: texto('nombre'),
      apellido: texto('apellido'),
      email: texto('email'),
      telefono: opcional('telefono'),
      domicilio: opcional('domicilio'),
      genero: Genero.desdeNombre(json['genero']),
    );
  }
}
