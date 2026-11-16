import 'package:flutter/material.dart';

/// Textos de la pantalla pública «Contacto».
abstract final class TextosContacto {
  static const titulo = '¡Ponete en contacto con nosotros!';
  static const subtitulo =
      'Dejanos tu consulta y te responderemos a la brevedad.';

  /// Datos institucionales del centro: (icono, rótulo, valor).
  ///
  /// PENDIENTE: valores de referencia; reemplazar por los datos reales del
  /// centro (o traerlos del backend cuando exista el endpoint).
  static const datos = <(IconData, String, String)>[
    (Icons.location_on_outlined, 'DIRECCIÓN', 'Av. Italia 2500, Montevideo'),
    (Icons.phone_outlined, 'TELÉFONOS', '2400 0000 – 2401 0000'),
    (Icons.mail_outline, 'MAIL', 'proyectomedisync@gmail.com'),
  ];

  static const campoNombre = 'Nombre';
  static const campoCorreo = 'Correo electrónico';
  static const campoMensaje = 'Comentario o mensaje';

  static const ayudaNombre = 'Tu nombre y apellido';
  static const ayudaCorreo = 'nombre@ejemplo.com';
  static const ayudaMensaje = 'Contanos en qué podemos ayudarte';

  static const errorNombre = 'Ingresá tu nombre';
  static const errorCorreoVacio = 'Ingresá tu correo electrónico';
  static const errorCorreoInvalido = 'Ingresá un correo electrónico válido';
  static const errorMensaje = 'Escribí tu comentario o mensaje';

  static const botonEnviar = 'Enviar';
  static const envioExitoso =
      '¡Gracias! Recibimos tu mensaje y te enviamos una confirmación a tu correo.';
  static const envioFallido =
      'No pudimos enviar tu mensaje. Intentá nuevamente.';
}
