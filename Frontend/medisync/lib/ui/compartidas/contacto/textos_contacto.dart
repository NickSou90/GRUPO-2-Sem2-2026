import 'package:flutter/material.dart';

/// Textos de la pantalla pública «Contacto».
abstract final class TextosContacto {
  static const titulo = '¡Ponte en contacto con nosotros!';
  static const subtitulo =
      'Déjanos tu consulta y te responderemos a la brevedad.';

  /// Datos institucionales del centro: (icono, rótulo, valor).
  ///
  /// PENDIENTE: valores de referencia; reemplazar por los datos reales del
  /// centro (o traerlos del backend cuando exista el endpoint).
  static const datos = <(IconData, String, String)>[
    (Icons.location_on_outlined, 'DIRECCIÓN', 'Av. Italia 2500, Montevideo'),
    (Icons.phone_outlined, 'TELÉFONOS', '2400 0000 – 2401 0000'),
    (Icons.mail_outline, 'CORREO', 'proyectomedisync@gmail.com'),
  ];

  static const campoNombre = 'Nombre';
  static const campoCorreo = 'Correo electrónico';
  static const campoMensaje = 'Comentario o mensaje';

  static const ayudaNombre = 'Tu nombre y apellido';
  static const ayudaCorreo = 'nombre@ejemplo.com';
  static const ayudaMensaje = 'Cuéntanos en qué podemos ayudarte';

  static const errorNombre = 'Ingresa tu nombre';
  static const errorCorreoVacio = 'Ingresa tu correo electrónico';
  static const errorCorreoInvalido = 'Ingresa un correo electrónico válido';
  static const errorMensaje = 'Escribe tu comentario o mensaje';

  static const botonEnviar = 'Enviar';
  static const envioExitoso =
      '¡Gracias! Recibimos tu mensaje y te enviamos una confirmación a tu correo.';
  static const envioFallido =
      'No pudimos enviar tu mensaje. Inténtalo de nuevo.';
}
