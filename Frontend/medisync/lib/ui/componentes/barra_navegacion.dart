import 'package:flutter/material.dart';

import '../estilos/app_theme.dart';

class OpcionNavegacion {
  const OpcionNavegacion({
    required this.texto,
    this.onSeleccionar,
    this.seleccionada = false,
  });

  final String texto;
  final VoidCallback? onSeleccionar;
  final bool seleccionada;
}

class BarraNavegacion extends StatelessWidget implements PreferredSizeWidget {
  const BarraNavegacion({
    super.key,
    this.opciones = const [],
    this.acciones = const [],
  });

  final List<OpcionNavegacion> opciones;
  final List<Widget> acciones;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final extendida =
            constraints.maxWidth >= 1120 &&
            MediaQuery.textScalerOf(context).scale(14) <= 20;

        return AppBar(
          automaticallyImplyLeading: false,
          title: const Text('mediSync'),
          shape: Border(
            bottom: BorderSide(color: Theme.of(context).dividerColor),
          ),
          actions: [
            if (opciones.isNotEmpty && extendida)
              SizedBox(
                width: constraints.maxWidth * 0.65,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.espacioMd,
                  ),
                  child: Row(
                    children: opciones.map((opcion) {
                      return Padding(
                        padding: const EdgeInsets.all(AppTheme.espacioXs),
                        child: TextButton(
                          onPressed: opcion.onSeleccionar,
                          style: TextButton.styleFrom(
                            backgroundColor: opcion.seleccionada
                                ? Theme.of(context).colorScheme.primaryContainer
                                : null,
                          ),
                          child: Semantics(
                            selected: opcion.seleccionada,
                            child: Text(opcion.texto),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              )
            else if (opciones.isNotEmpty)
              PopupMenuButton<int>(
                tooltip: 'Abrir navegación',
                icon: const Icon(Icons.menu),
                onSelected: (index) => opciones[index].onSeleccionar?.call(),
                itemBuilder: (context) => [
                  for (var index = 0; index < opciones.length; index++)
                    CheckedPopupMenuItem<int>(
                      value: index,
                      enabled: opciones[index].onSeleccionar != null,
                      checked: opciones[index].seleccionada,
                      child: Text(opciones[index].texto),
                    ),
                ],
              ),
            ...acciones,
          ],
        );
      },
    );
  }
}
