import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_localizations.dart';

export 'app_localizations.dart' show AppLocalizations;

/// Idioma elegido en «Preferencias». [automatico] sigue al dispositivo.
///
/// Para sumar un idioma: agregar su `app_<código>.arb` en `lib/l10n` y un
/// valor acá con su nombre en ese mismo idioma.
enum PreferenciaIdioma {
  automatico(null, null),
  espanol('es', 'Español'),
  ingles('en', 'English');

  const PreferenciaIdioma(this.codigo, this.nombrePropio);

  /// Código ISO 639-1 que se guarda en el dispositivo; `null` en automático.
  final String? codigo;

  /// Nombre del idioma escrito en ese idioma (no se traduce).
  final String? nombrePropio;

  static PreferenciaIdioma desdeCodigo(String? codigo) =>
      values.firstWhere((p) => p.codigo == codigo, orElse: () => automatico);
}

/// Idioma usado cuando el del dispositivo no está entre los disponibles.
const idiomaPorDefecto = Locale('es');

/// Elige el idioma a mostrar: el primero del dispositivo que la app tenga
/// traducido; si ninguno, español.
Locale resolverIdioma(List<Locale>? delDispositivo, Iterable<Locale> disponibles) {
  final codigos = disponibles.map((l) => l.languageCode).toSet();
  for (final locale in delDispositivo ?? const <Locale>[]) {
    if (codigos.contains(locale.languageCode)) {
      return Locale(locale.languageCode);
    }
  }
  return idiomaPorDefecto;
}

/// Guarda y expone el idioma elegido; se guarda solo en el dispositivo.
class IdiomaController extends ChangeNotifier {
  static const clavePreferencia = 'medisync.idioma';

  PreferenciaIdioma _preferencia = PreferenciaIdioma.automatico;
  Future<SharedPreferences>? _preferencias;
  Future<void>? _carga;

  PreferenciaIdioma get preferencia => _preferencia;

  /// Idioma forzado para `MaterialApp.locale`; `null` = el del dispositivo.
  Locale? get locale => switch (_preferencia.codigo) {
    final codigo? => Locale(codigo),
    null => null,
  };

  Future<SharedPreferences> get _preferenciasLocales =>
      _preferencias ??= SharedPreferences.getInstance();

  Future<void> cargar() => _carga ??= _cargar();

  Future<void> _cargar() async {
    final preferencias = await _preferenciasLocales;
    _preferencia = PreferenciaIdioma.desdeCodigo(
      preferencias.getString(clavePreferencia),
    );
    notifyListeners();
  }

  Future<void> cambiar(PreferenciaIdioma nueva) async {
    await cargar();
    if (nueva == _preferencia) return;
    final preferencias = await _preferenciasLocales;
    final codigo = nueva.codigo;
    final guardado = codigo == null
        ? await preferencias.remove(clavePreferencia)
        : await preferencias.setString(clavePreferencia, codigo);
    if (!guardado) {
      throw Exception('No se pudo guardar la preferencia de idioma.');
    }
    _preferencia = nueva;
    notifyListeners();
  }
}

class IdiomaScope extends InheritedWidget {
  const IdiomaScope({super.key, required this.controller, required super.child});

  final IdiomaController controller;

  static IdiomaController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<IdiomaScope>()?.controller;

  @override
  bool updateShouldNotify(IdiomaScope oldWidget) =>
      controller != oldWidget.controller;
}

final AppLocalizations _textosEnEspanol = lookupAppLocalizations(
  idiomaPorDefecto,
);

AppLocalizations _textosActuales = _textosEnEspanol;

/// Textos del idioma en uso, para código sin `BuildContext` (view models,
/// clases `Textos*`). Los widgets usan `context.textos`.
///
/// Lo actualiza [IdiomaActual]; sin él (tests con un `MaterialApp` propio)
/// es español.
AppLocalizations get textosActuales => _textosActuales;

/// Publica el idioma en uso para [textosActuales] y rearma su hijo cuando el
/// idioma cambia, para que ningún texto quede en el idioma anterior.
class IdiomaActual extends StatelessWidget {
  const IdiomaActual({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    _textosActuales = AppLocalizations.of(context) ?? _textosEnEspanol;
    return KeyedSubtree(key: ValueKey(locale.languageCode), child: child);
  }
}

/// Vuelve [textosActuales] a español (para tests que cambian el idioma).
@visibleForTesting
void reiniciarTextosActuales() => _textosActuales = _textosEnEspanol;

extension TextosDeContexto on BuildContext {
  /// Textos en el idioma actual. Sin traducciones cargadas (por ejemplo, un
  /// test con un `MaterialApp` propio) devuelve los de español.
  AppLocalizations get textos =>
      AppLocalizations.of(this) ?? _textosEnEspanol;
}
