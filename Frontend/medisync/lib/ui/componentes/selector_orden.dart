import 'package:flutter/material.dart';

import '../../l10n/idioma_app.dart';
import '../estilos/app_theme.dart';

/// «Ordenar por» y «Orden» (ascendente o descendente) de un listado, con el
/// mismo aspecto que los listados del administrador. En pantallas angostas
/// los dos selectores van uno debajo del otro.
class SelectorOrden extends StatelessWidget {
  const SelectorOrden({
    super.key,
    required this.clave,
    required this.campos,
    required this.campo,
    required this.ascendente,
    required this.onCambio,
  });

  /// Prefijo de las claves de los selectores (`<clave>-campo` y
  /// `<clave>-direccion`), para encontrarlos en los tests.
  final String clave;

  /// Campos posibles: valor → texto que se muestra.
  final Map<String, String> campos;
  final String campo;
  final bool ascendente;

  /// Recibe el campo y la dirección elegidos.
  final void Function(String campo, bool ascendente) onCambio;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final ordenarPor = DropdownButtonFormField<String>(
        key: ValueKey('$clave-campo'),
        isExpanded: true,
        initialValue: campo,
        decoration: InputDecoration(labelText: textosActuales.admOrdenarPor),
        items: [
          for (final MapEntry(key: valor, value: texto) in campos.entries)
            DropdownMenuItem(value: valor, child: Text(texto)),
        ],
        onChanged: (valor) {
          if (valor != null) onCambio(valor, ascendente);
        },
      );
      final direccion = DropdownButtonFormField<String>(
        key: ValueKey('$clave-direccion'),
        isExpanded: true,
        initialValue: ascendente ? 'asc' : 'desc',
        decoration: InputDecoration(labelText: textosActuales.admOrden),
        items: [
          DropdownMenuItem(
            value: 'asc',
            child: Text(textosActuales.admAscendente),
          ),
          DropdownMenuItem(
            value: 'desc',
            child: Text(textosActuales.admDescendente),
          ),
        ],
        onChanged: (valor) {
          if (valor != null) onCambio(campo, valor == 'asc');
        },
      );
      if (constraints.maxWidth < AppTheme.anchoMovil) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppTheme.espacioMd,
          children: [ordenarPor, direccion],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppTheme.espacioMd,
        children: [
          Expanded(child: ordenarPor),
          Expanded(child: direccion),
        ],
      );
    },
  );
}
