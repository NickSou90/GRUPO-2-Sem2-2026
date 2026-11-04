import 'package:flutter/material.dart';

import '../../componentes/barra_navegacion.dart';
import '../../estilos/app_theme.dart';

enum SeccionPublica {
  iniciarSesion('Iniciar sesión'),
  registrarse('Registrarse');

  const SeccionPublica(this.texto);

  final String texto;
}

class NavbarPublica extends StatelessWidget implements PreferredSizeWidget {
  const NavbarPublica({super.key, this.onSeleccionar});

  final ValueChanged<SeccionPublica>? onSeleccionar;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final compacta = MediaQuery.sizeOf(context).width < 480;
    final seleccionar = onSeleccionar;
    final padding = EdgeInsets.symmetric(
      horizontal: compacta ? AppTheme.espacioSm : AppTheme.espacioMd,
      vertical: AppTheme.espacioSm,
    );
    final texto = TextStyle(fontSize: compacta ? 12 : 14);

    return LayoutBuilder(
      builder: (context, constraints) => BarraNavegacion(
        acciones: [
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.68),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    style: TextButton.styleFrom(
                      padding: padding,
                      textStyle: texto,
                    ),
                    onPressed: seleccionar == null
                        ? null
                        : () => seleccionar(SeccionPublica.iniciarSesion),
                    autofocus: false,
                    child: const Text('Iniciar sesión'),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.espacioSm,
                    ),
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        padding: padding,
                        textStyle: texto,
                      ),
                      onPressed: seleccionar == null
                          ? null
                          : () => seleccionar(SeccionPublica.registrarse),
                      child: const Text('Registrarse'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
