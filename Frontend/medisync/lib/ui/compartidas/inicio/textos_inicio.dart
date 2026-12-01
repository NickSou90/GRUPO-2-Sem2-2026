import 'package:flutter/material.dart';

/// Textos de la pantalla pública (antes de iniciar sesión).
abstract final class TextosInicio {
  static const titulo = 'Gestión médica inteligente y conectada';
  static const descripcion =
      'Centralizamos la atención al paciente y los flujos de trabajo '
      'clínicos para clínicas y hospitales modernos. Súmate a la plataforma '
      'líder.';
  static const antetituloNovedades = 'Novedades publicadas';
  static const tituloNovedades = 'Últimas novedades';

  /// Descriptores de lo que ofrece el sistema: solo informativos, no son
  /// botones.
  static const descriptores = <(IconData, String)>[
    (Icons.assignment_outlined, 'Historias clínicas'),
    (Icons.calendar_today_outlined, 'Reservar consultas'),
    (Icons.forum_outlined, 'Telemedicina'),
  ];
}
