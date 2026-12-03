import 'dart:async';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/l10n/idioma_app.dart';

/// Configuración común a todos los tests de esta carpeta.
///
/// El entorno de pruebas simula un dispositivo en inglés (en-US). La app
/// sigue el idioma del dispositivo, así que acá se fija español para que los
/// tests vean los mismos textos que antes del inglés. Un test que quiera otro
/// idioma puede cambiar `tester.platformDispatcher.localesTestValue`.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    binding.platformDispatcher.localesTestValue = const [Locale('es', 'UY')];
    binding.platformDispatcher.localeTestValue = const Locale('es', 'UY');
  });
  tearDown(binding.platformDispatcher.clearLocaleTestValue);
  tearDown(reiniciarTextosActuales);
  tearDown(binding.platformDispatcher.clearLocalesTestValue);
  await testMain();
}
