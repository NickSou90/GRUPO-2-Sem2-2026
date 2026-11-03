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
    this.opcionesExtendidas,
    this.opcionesCompactas,
  });

  static const rutaLogo = 'assets/images/medisync_logo.png';

  final List<OpcionNavegacion> opciones;
  final List<Widget> acciones;
  final Widget? opcionesExtendidas;
  final Widget? opcionesCompactas;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  Widget _menuCompacto() => PopupMenuButton<int>(
    tooltip: 'Abrir navegación',
    icon: const Icon(Icons.menu),
    onSelected: (index) => opciones[index].onSeleccionar?.call(),
    itemBuilder: (context) => [
      for (var index = 0; index < opciones.length; index++)
        CheckedPopupMenuItem<int>(
          value: index,
          enabled: opciones[index].onSeleccionar != null,
          checked: opciones[index].seleccionada,
          child: Text(
            opciones[index].texto,
            style: AppTheme.textoNavegacion,
          ),
        ),
    ],
  );

  Widget _menuExtendido(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: AppTheme.espacioSm),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final opcion in opciones)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.espacioXs),
            child: TextButton(
              onPressed: opcion.onSeleccionar,
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.primario,
                backgroundColor: opcion.seleccionada
                    ? AppTheme.primarioSuave
                    : null,
                textStyle: AppTheme.textoNavegacion,
              ),
              child: Semantics(
                selected: opcion.seleccionada,
                child: Text(opcion.texto),
              ),
            ),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final extendida =
            opcionesExtendidas != null ||
            (opcionesCompactas == null &&
                constraints.maxWidth >= 1120 &&
                MediaQuery.textScalerOf(context).scale(14) <= 20);

        return AppBar(
          automaticallyImplyLeading: false,
          centerTitle: true,
          leadingWidth: 64,
          leading: Padding(
            padding: const EdgeInsets.all(AppTheme.espacioXs),
            child: Image.asset(
              rutaLogo,
              key: const ValueKey('medisync-logo'),
              fit: BoxFit.contain,
              semanticLabel: 'MediSync Salud conectada',
            ),
          ),
          title: extendida
              ? Center(
                  child: opcionesExtendidas ?? _menuExtendido(context),
                )
              : const SizedBox.shrink(),
          shape: Border(
            bottom: BorderSide(color: Theme.of(context).dividerColor),
          ),
          actions: [
            if (!extendida && (opciones.isNotEmpty || opcionesCompactas != null))
              opcionesCompactas ?? _menuCompacto(),
            ...acciones,
          ],
        );
      },
    );
  }
}
