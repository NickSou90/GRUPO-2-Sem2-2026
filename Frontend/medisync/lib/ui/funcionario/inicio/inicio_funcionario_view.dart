import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../estilos/app_theme.dart';
import '../componentes/navbar_funcionario.dart';

class InicioFuncionarioView extends StatelessWidget {
  const InicioFuncionarioView({super.key});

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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Inicio de funcionario',
                  style: tema.textTheme.headlineLarge,
                ),
                const SizedBox(height: AppTheme.espacioLg),
                const Text('MÓDULOS Y FUNCIONES DISPONIBLES'),
                const SizedBox(height: AppTheme.espacioMd),
                for (final seccion
                    in SeccionFuncionario.values
                        .skip(1)
                        .where((item) => item != SeccionFuncionario.perfil))
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppTheme.espacioMd),
                    child: Card(
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => context.goNamed(seccion.ruta.name),
                        child: Padding(
                          padding: const EdgeInsets.all(AppTheme.espacioLg),
                          child: Row(
                            children: [
                              Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  color: tema.colorScheme.secondaryContainer,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  seccion.icono,
                                  color: tema.colorScheme.primary,
                                ),
                              ),
                              const SizedBox(width: AppTheme.espacioMd),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      seccion.texto,
                                      style: tema.textTheme.titleMedium,
                                    ),
                                    const SizedBox(height: AppTheme.espacioXs),
                                    Text(seccion.descripcion),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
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
