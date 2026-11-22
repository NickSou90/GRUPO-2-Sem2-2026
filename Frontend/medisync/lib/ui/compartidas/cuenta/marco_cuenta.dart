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

  /// Mismo ancho máximo y margen que `PaginaContenido`: la navegación ocupa
  /// la izquierda de ese ancho y la pantalla actual el resto, así los bordes
  /// quedan alineados con los del resto de la web.
  Widget _lateral() => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: AppTheme.anchoContenido),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(
              left: AppTheme.espacioLg,
              top: AppTheme.espacioLg,
            ),
            child: SizedBox(
              width: AppTheme.anchoMenuCuenta,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppTheme.superficie,
                  borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
                  border: Border.all(color: AppTheme.borde),
                  boxShadow: AppTheme.sombraTarjeta,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppTheme.espacioSm),
                  child: Column(
                    // Solo el alto de las opciones: la tarjeta no sigue
                    // hasta el final de la página.
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final seccion in SeccionCuenta.values) ...[
                        if (seccion != SeccionCuenta.values.first)
                          const SizedBox(height: AppTheme.espacioXs),
                        _OpcionLateral(
                          key: claveOpcion(seccion),
                          seccion: seccion,
                          seleccionada: seccion == actual,
                          onTap: () => _seleccionar(seccion),
                        ),
                      ],
                    ],
                  ),
                ),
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

/// Opción de la navegación lateral: ícono (en su recuadro) y texto. La
/// actual va en azul sobre fondo celeste, con una marca a la izquierda; las
/// demás se resaltan al pasar el mouse.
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
    final forma = BorderRadius.circular(AppTheme.radio);
    return Semantics(
      selected: seleccionada,
      button: true,
      child: Material(
        color: seleccionada ? AppTheme.primarioSuave : Colors.transparent,
        borderRadius: forma,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          hoverColor: AppTheme.primarioSuave,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppTheme.altoOpcionMenuCuenta,
            ),
            // IntrinsicHeight: la marca acompaña el alto de la fila aunque el
            // texto crezca.
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Marca de la opción actual.
                  ColoredBox(
                    color: seleccionada
                        ? AppTheme.primario
                        : Colors.transparent,
                    child: const SizedBox(width: AppTheme.anchoMarcaMenuCuenta),
                  ),
                  const SizedBox(width: AppTheme.espacioSm),
                  Center(
                    child: Container(
                      width: AppTheme.ladoIconoMenuCuenta,
                      height: AppTheme.ladoIconoMenuCuenta,
                      decoration: BoxDecoration(
                        color: seleccionada
                            ? AppTheme.superficie
                            : AppTheme.fondoControl,
                        borderRadius: BorderRadius.circular(
                          AppTheme.radioCampo,
                        ),
                      ),
                      child: Icon(seccion.icono, size: 18, color: color),
                    ),
                  ),
                  const SizedBox(
                    width: AppTheme.espacioSm + AppTheme.espacioXs,
                  ),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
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
                  ),
                  const SizedBox(width: AppTheme.espacioSm),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
