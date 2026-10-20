import 'package:flutter/material.dart';

import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import '../navegacion/seccion_admin.dart';

class SeccionAdminView extends StatelessWidget {
  const SeccionAdminView({super.key, required this.seccion});

  final SeccionAdmin seccion;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppTheme.anchoContenido),
        child: SingleChildScrollView(
          primary: false,
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.espacioLg),
            child: SizedBox(
              width: double.infinity,
              child: Tarjeta(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      seccion.icono,
                      size: 40,
                      color: tema.colorScheme.primary,
                    ),
                    const SizedBox(height: AppTheme.espacioMd),
                    Text(seccion.texto, style: tema.textTheme.headlineLarge),
                    const SizedBox(height: AppTheme.espacioSm),
                    Text(seccion.descripcion),
                    const SizedBox(height: AppTheme.espacioLg),
                    const Text('Pantalla en construcción'),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
