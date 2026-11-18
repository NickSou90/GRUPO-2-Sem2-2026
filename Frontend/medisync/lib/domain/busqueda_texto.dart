/// Búsquedas y ordenamientos de texto sin distinguir mayúsculas ni tildes:
/// "velez" encuentra "Vélez" y "VÉLEZ" encuentra "velez". Mismo criterio que
/// el backend (función `normalizar_busqueda`, migración V11).
library;

/// Letras con tilde o diéresis → letra base (ya en minúscula). Cubre el
/// español y los acentos más comunes de nombres y apellidos de otros idiomas.
const Map<String, String> _sinDiacriticos = {
  'á': 'a',
  'à': 'a',
  'â': 'a',
  'ä': 'a',
  'ã': 'a',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'í': 'i',
  'ì': 'i',
  'î': 'i',
  'ï': 'i',
  'ó': 'o',
  'ò': 'o',
  'ô': 'o',
  'ö': 'o',
  'õ': 'o',
  'ú': 'u',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ñ': 'n',
  'ç': 'c',
};

final RegExp _espacios = RegExp(r'\s+');

/// `trim` + minúsculas + sin tildes + espacios seguidos colapsados a uno.
String normalizarBusqueda(String texto) {
  final buffer = StringBuffer();
  for (final caracter in texto.trim().toLowerCase().split('')) {
    buffer.write(_sinDiacriticos[caracter] ?? caracter);
  }
  return buffer.toString().replaceAll(_espacios, ' ');
}

/// `true` si [texto] contiene [busqueda] sin distinguir mayúsculas ni tildes.
/// Una búsqueda vacía coincide con todo.
bool contieneBusqueda(String texto, String busqueda) =>
    normalizarBusqueda(texto).contains(normalizarBusqueda(busqueda));

/// Orden alfabético sin distinguir mayúsculas ni tildes ("Álvarez" queda
/// antes que "Bentancor").
int compararSinTildes(String a, String b) =>
    normalizarBusqueda(a).compareTo(normalizarBusqueda(b));
