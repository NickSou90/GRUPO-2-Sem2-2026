import 'package:flutter/material.dart';

import '../../../l10n/idioma_app.dart';

/// Textos de la pantalla pública (antes de iniciar sesión), en el idioma en
/// uso.
abstract final class TextosInicio {
  static String get titulo => textosActuales.inicioTitulo;
  static String get descripcion => textosActuales.inicioDescripcion;
  static String get antetituloNovedades =>
      textosActuales.inicioAntetituloNovedades;
  static String get tituloNovedades => textosActuales.inicioTituloNovedades;

  /// Descriptores de lo que ofrece el sistema: solo informativos, no son
  /// botones.
  static List<(IconData, String)> get descriptores => [
    (Icons.assignment_outlined, textosActuales.inicioHistoriasClinicas),
    (Icons.calendar_today_outlined, textosActuales.inicioReservarConsultas),
    (Icons.forum_outlined, textosActuales.inicioTelemedicina),
  ];
}
