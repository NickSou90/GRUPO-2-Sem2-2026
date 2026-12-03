// Nombres de días y meses, y fechas escritas, en el idioma activo.
// Se arman con los textos del .arb (no con `intl`) para que funcionen igual
// en la app y en los tests que no cargan las traducciones.
import 'idioma_app.dart';

/// Días de la semana con mayúscula inicial, de lunes a domingo.
List<String> get nombresDias => textosActuales.fechaDias.split(',');

/// Meses en minúscula en español («enero») y con mayúscula en inglés.
List<String> get nombresMeses => textosActuales.fechaMeses.split(',');

/// «Miércoles» / «Wednesday».
String nombreDia(DateTime fecha) => nombresDias[fecha.weekday - 1];

/// «noviembre» / «November».
String nombreMes(int mes) => nombresMeses[mes - 1];

/// «Noviembre 2026» / «November 2026».
String mesYAnio(DateTime fecha) {
  final mes = nombreMes(fecha.month);
  return '${mes[0].toUpperCase()}${mes.substring(1)} ${fecha.year}';
}

/// «5 de noviembre» / «November 5».
String fechaDiaMes(DateTime fecha) =>
    textosActuales.fechaDiaMes(fecha.day, nombreMes(fecha.month));

/// «5 de noviembre de 2026» / «November 5, 2026».
String fechaLargaTexto(DateTime fecha) => textosActuales.fechaLarga(
  fecha.day,
  nombreMes(fecha.month),
  fecha.year,
);

/// «Miércoles 5 de noviembre de 2026» / «Wednesday, November 5, 2026».
String fechaConDia(DateTime fecha) =>
    textosActuales.fechaConDia(nombreDia(fecha), fechaLargaTexto(fecha));

/// «Miércoles 5 de noviembre» / «Wednesday, November 5».
String fechaConDiaSinAnio(DateTime fecha) =>
    textosActuales.fechaConDia(nombreDia(fecha), fechaDiaMes(fecha));
