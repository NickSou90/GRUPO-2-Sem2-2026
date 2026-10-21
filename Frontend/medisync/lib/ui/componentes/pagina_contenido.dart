import 'package:flutter/material.dart';

import '../estilos/app_theme.dart';

class PaginaContenido extends StatelessWidget {
  const PaginaContenido({
    super.key,
    required this.titulo,
    required this.child,
    this.descripcion,
    this.mostrarEncabezado = true,
  });

  final String titulo;
  final String? descripcion;
  final Widget child;
  final bool mostrarEncabezado;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: AppTheme.anchoContenido),
      child: SingleChildScrollView(
        primary: false,
        padding: const EdgeInsets.all(AppTheme.espacioLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (mostrarEncabezado) ...[
              Text(titulo, style: Theme.of(context).textTheme.headlineLarge),
              if (descripcion != null) ...[
                const SizedBox(height: AppTheme.espacioSm),
                Text(descripcion!),
              ],
              const SizedBox(height: AppTheme.espacioLg),
            ],
            child,
          ],
        ),
      ),
    ),
  );
}

class PaginaProvisional extends StatelessWidget {
  const PaginaProvisional({super.key, required this.titulo});

  final String titulo;

  @override
  Widget build(BuildContext context) => PaginaContenido(
    titulo: titulo,
    child: const Text('Esta funcionalidad está pendiente de implementación.'),
  );
}
