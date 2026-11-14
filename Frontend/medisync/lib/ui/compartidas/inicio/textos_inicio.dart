import 'package:flutter/material.dart';

/// Textos de la pantalla pública (antes de iniciar sesión).
abstract final class TextosInicio {
  static const titulo = 'Gestión Médica Inteligente y Conectada';
  static const descripcion =
      'Centralizamos la atención al paciente y los flujos de trabajo '
      'clínicos para clínicas y hospitales modernos. Únete a la plataforma '
      'líder.';
  static const antetituloNovedades = 'Novedades Publicadas';
  static const tituloNovedades = 'Últimas Novedades';

  /// Descriptores de lo que ofrece el sistema: solo informativos, no son
  /// botones.
  static const descriptores = <(IconData, String)>[
    (Icons.assignment_outlined, 'Historias Clínicas'),
    (Icons.calendar_today_outlined, 'Citas Online'),
    (Icons.forum_outlined, 'Telemedicina'),
    (Icons.receipt_long_outlined, 'Facturación'),
  ];
}
