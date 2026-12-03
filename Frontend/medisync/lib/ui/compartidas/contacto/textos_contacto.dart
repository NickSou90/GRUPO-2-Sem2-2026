import 'package:flutter/material.dart';

import '../../../l10n/idioma_app.dart';

/// Textos de la pantalla pública «Contacto», en el idioma en uso.
abstract final class TextosContacto {
  static String get titulo => textosActuales.contactoTitulo;
  static String get subtitulo => textosActuales.contactoSubtitulo;

  /// Datos institucionales del centro: (icono, rótulo, valor).
  ///
  /// PENDIENTE: valores de referencia; reemplazar por los datos reales del
  /// centro (o traerlos del backend cuando exista el endpoint).
  static List<(IconData, String, String)> get datos => [
    (
      Icons.location_on_outlined,
      textosActuales.contactoRotuloDireccion,
      'Av. Italia 2500, Montevideo',
    ),
    (
      Icons.phone_outlined,
      textosActuales.contactoRotuloTelefonos,
      '2400 0000 – 2401 0000',
    ),
    (
      Icons.mail_outline,
      textosActuales.contactoRotuloCorreo,
      'proyectomedisync@gmail.com',
    ),
  ];

  static String get campoNombre => textosActuales.comunNombre;
  static String get campoCorreo => textosActuales.comunCorreoElectronico;
  static String get campoMensaje => textosActuales.contactoCampoMensaje;

  static String get ayudaNombre => textosActuales.contactoAyudaNombre;
  static String get ayudaCorreo => textosActuales.contactoAyudaCorreo;
  static String get ayudaMensaje => textosActuales.contactoAyudaMensaje;

  static String get errorNombre => textosActuales.contactoErrorNombre;
  static String get errorCorreoVacio => textosActuales.contactoErrorCorreoVacio;
  static String get errorCorreoInvalido =>
      textosActuales.contactoErrorCorreoInvalido;
  static String get errorMensaje => textosActuales.contactoErrorMensaje;

  static String get botonEnviar => textosActuales.comunEnviar;
  static String get envioExitoso => textosActuales.contactoEnvioExitoso;
  static String get envioFallido => textosActuales.contactoEnvioFallido;
}
