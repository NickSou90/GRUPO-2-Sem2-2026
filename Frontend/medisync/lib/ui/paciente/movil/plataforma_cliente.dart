import 'package:flutter/foundation.dart';

/// true cuando la app corre en dispositivo móvil/nativo (Android);
/// false cuando corre en la web.
///
/// ÚNICO punto de `lib/` permitido para `kIsWeb`: si la fase de conexión
/// necesita distinguir web vs. tablet u otras variantes, se cambia acá.
/// Todos los demás archivos importan `esClienteMovil`.
const bool esClienteMovil = !kIsWeb;
