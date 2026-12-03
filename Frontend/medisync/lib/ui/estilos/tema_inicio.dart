import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/idioma_app.dart';
import 'app_theme.dart';

class TemaInicioController extends ChangeNotifier {
  static const clavePreferencia = 'medisync.tema.inicios.oscuro';

  bool _oscuro = false;
  Future<SharedPreferences>? _preferencias;
  Future<void>? _carga;

  bool get oscuro => _oscuro;

  Future<SharedPreferences> get _preferenciasLocales =>
      _preferencias ??= SharedPreferences.getInstance();

  Future<void> cargar() => _carga ??= _cargar();

  Future<void> _cargar() async {
    final preferencias = await _preferenciasLocales;
    _oscuro = preferencias.getBool(clavePreferencia) ?? false;
    notifyListeners();
  }

  Future<void> alternar() async {
    await cargar();
    final nuevoValor = !_oscuro;
    final guardado = await (await _preferenciasLocales).setBool(
      clavePreferencia,
      nuevoValor,
    );
    if (!guardado) {
      throw Exception('No se pudo guardar la preferencia del tema.');
    }
    _oscuro = nuevoValor;
    notifyListeners();
  }
}

class TemaInicioScope extends InheritedWidget {
  const TemaInicioScope({
    super.key,
    required this.controller,
    required super.child,
  });

  final TemaInicioController controller;

  static TemaInicioController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TemaInicioScope>()?.controller;

  @override
  bool updateShouldNotify(TemaInicioScope oldWidget) =>
      controller != oldWidget.controller;
}

class TemaInicioLocal extends StatelessWidget {
  const TemaInicioLocal({
    super.key,
    required this.child,
    this.publico = false,
  });

  final Widget child;
  final bool publico;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.temaInicio(
        oscuro: Theme.of(context).brightness == Brightness.dark,
        publico: publico,
      ),
      child: child,
    );
  }
}

class SelectorTemaInicio extends StatelessWidget {
  const SelectorTemaInicio({super.key, this.compacto = false});

  final bool compacto;

  @override
  Widget build(BuildContext context) {
    final controlador = TemaInicioScope.maybeOf(context);
    final paleta = AppTheme.paleta(context);
    final oscuro = controlador?.oscuro ?? false;
    final textos = context.textos;
    final mensaje = oscuro ? textos.temaCambiarAClaro : textos.temaCambiarAOscuro;
    final alternar = controlador == null
        ? null
        : () => alternarConAviso(context, controlador);
    if (compacto) {
      return Tooltip(
        message: mensaje,
        child: IconButton(
          key: const ValueKey('selector-tema-inicio'),
          onPressed: alternar,
          color: paleta.primario,
          icon: Icon(
            oscuro ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
          ),
        ),
      );
    }
    return Tooltip(
      message: mensaje,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            textos.temaModoOscuro,
            style: TextStyle(color: paleta.textoSecundario),
          ),
          Switch(
            key: const ValueKey('selector-tema-inicio'),
            value: oscuro,
            onChanged: controlador == null
                ? null
                : (_) => alternarConAviso(context, controlador),
          ),
        ],
      ),
    );
  }

  /// Cambia el modo de color y, si no se pudo guardar, lo avisa con un
  /// mensaje. Lo usan este selector y la pantalla «Preferencias».
  static Future<void> alternarConAviso(
    BuildContext context,
    TemaInicioController controlador,
  ) async {
    try {
      await controlador.alternar();
    } on Exception {
      if (!context.mounted) return;
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(context.textos.temaNoGuardado)),
        );
    }
  }
}
