import 'package:flutter/material.dart';

import '../../estilos/app_theme.dart';
import 'seccion_cuenta.dart';

/// Marco de las pantallas de la cuenta (Mi perfil, Preferencias,
/// Seguridad): una navegación para pasar de una a otra y, al lado, la
/// pantalla actual ([child]).
///
/// En pantallas anchas la navegación va a la izquierda; en angostas (y en
/// móvil) pasa arriba, como una fila de opciones desplazable.
class MarcoCuenta extends StatelessWidget {
  const MarcoCuenta({
    super.key,
    required this.actual,
    required this.onSeleccionar,
    required this.child,
  });

  final SeccionCuenta actual;
  final ValueChanged<SeccionCuenta> onSeleccionar;
  final Widget child;

  static Key claveOpcion(SeccionCuenta seccion) =>
      ValueKey('nav-cuenta-${seccion.name}');

  void _seleccionar(SeccionCuenta seccion) {
    if (seccion != actual) onSeleccionar(seccion);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= AppTheme.anchoUmbralMenuCuentaLateral) {
          return _lateral();
        }
        return _superior();
      },
    );
  }

  Widget _lateral() => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: AppTheme.anchoContenido + AppTheme.anchoMenuCuenta,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: AppTheme.anchoMenuCuenta,
            child: Padding(
              padding: const EdgeInsets.only(
                left: AppTheme.espacioLg,
                top: AppTheme.espacioLg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final seccion in SeccionCuenta.values) ...[
                    _OpcionLateral(
                      key: claveOpcion(seccion),
                      seccion: seccion,
                      seleccionada: seccion == actual,
                      onTap: () => _seleccionar(seccion),
                    ),
                    const SizedBox(height: AppTheme.espacioXs),
                  ],
                ],
              ),
            ),
          ),
          Expanded(child: child),
        ],
      ),
    ),
  );

  Widget _superior() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(
          AppTheme.espacioMd,
          AppTheme.espacioMd,
          AppTheme.espacioMd,
          0,
        ),
        child: Row(
          children: [
            for (final seccion in SeccionCuenta.values) ...[
              ChoiceChip(
                key: claveOpcion(seccion),
                avatar: Icon(seccion.icono, size: 18),
                label: Text(seccion.texto),
                selected: seccion == actual,
                showCheckmark: false,
                onSelected: (_) => _seleccionar(seccion),
              ),
              const SizedBox(width: AppTheme.espacioSm),
            ],
          ],
        ),
      ),
      Expanded(child: child),
    ],
  );
}

/// Opción de la navegación lateral: ícono y texto; la actual, en azul sobre
/// fondo celeste.
class _OpcionLateral extends StatelessWidget {
  const _OpcionLateral({
    super.key,
    required this.seccion,
    required this.seleccionada,
    required this.onTap,
  });

  final SeccionCuenta seccion;
  final bool seleccionada;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = seleccionada ? AppTheme.primario : AppTheme.texto;
    return Semantics(
      selected: seleccionada,
      button: true,
      child: Material(
        color: seleccionada ? AppTheme.primarioSuave : Colors.transparent,
        borderRadius: BorderRadius.circular(AppTheme.radioPildora),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radioPildora),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.espacioMd,
              vertical: AppTheme.espacioSm + AppTheme.espacioXs,
            ),
            child: Row(
              children: [
                Icon(seccion.icono, size: 20, color: color),
                const SizedBox(width: AppTheme.espacioSm + AppTheme.espacioXs),
                Expanded(
                  child: Text(
                    seccion.texto,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        (seleccionada
                                ? AppTheme.textoNavegacionPublicaActiva
                                : AppTheme.textoNavegacionAdmin)
                            .copyWith(color: color),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
