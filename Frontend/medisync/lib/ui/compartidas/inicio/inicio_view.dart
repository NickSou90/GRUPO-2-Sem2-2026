import 'package:flutter/material.dart';

import '../../componentes/barra_navegacion.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';

class InicioView extends StatelessWidget {
  const InicioView({super.key});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Scaffold(
      appBar: const BarraNavegacion(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.espacioLg),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppTheme.anchoContenido,
              ),
              child: SizedBox(
                width: double.infinity,
                child: Tarjeta(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.health_and_safety_outlined,
                        size: 40,
                        color: tema.colorScheme.primary,
                      ),
                      const SizedBox(height: AppTheme.espacioMd),
                      Text(
                        'Bienvenido a mediSync',
                        style: tema.textTheme.headlineLarge,
                      ),
                      const SizedBox(height: AppTheme.espacioSm),
                      Text(
                        'Tu espacio de gestión de salud.',
                        style: tema.textTheme.bodyLarge,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
