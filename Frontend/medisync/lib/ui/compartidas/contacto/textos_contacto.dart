import 'package:flutter/material.dart';

/// Textos de la pantalla pública «Contacto».
abstract final class TextosContacto {
  static const titulo = '¡Póngase en contacto con nosotros!';
  static const subtitulo =
      'Déjenos su consulta y le responderemos a la brevedad.';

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

  static const ayudaNombre = 'Su nombre y apellido';
  static const ayudaCorreo = 'nombre@ejemplo.com';
  static const ayudaMensaje = 'Cuéntenos en qué podemos ayudarle';

  static const errorNombre = 'Ingrese su nombre';
  static const errorCorreoVacio = 'Ingrese su correo electrónico';
  static const errorCorreoInvalido = 'Ingrese un correo electrónico válido';
  static const errorMensaje = 'Escriba su comentario o mensaje';

  static const botonEnviar = 'Enviar';
  static const envioExitoso =
      '¡Gracias! Recibimos su mensaje y le enviamos una confirmación a su correo.';
  static const envioFallido =
      'No pudimos enviar su mensaje. Intente nuevamente.';
}
