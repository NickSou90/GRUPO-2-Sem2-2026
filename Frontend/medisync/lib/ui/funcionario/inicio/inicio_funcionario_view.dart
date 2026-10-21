import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/ruta_app.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import '../componentes/navbar_funcionario.dart';

class InicioFuncionarioView extends StatelessWidget {
  const InicioFuncionarioView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: NavbarFuncionario(
        seccionActual: SeccionFuncionario.inicio,
        onSeleccionar: (seccion) {
          switch (seccion) {
            case SeccionFuncionario.inicio:
              context.goNamed(RutaApp.funcionario.name);
            case SeccionFuncionario.altaTurno:
              break; // Se habilita con el merge del CU 4.1.
            case SeccionFuncionario.suspenderTurno:
              context.goNamed(RutaApp.funcionarioSuspenderTurno.name);
            case SeccionFuncionario.emitirOrden:
              break; // Fuera del brief F2.
          }
        },
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppTheme.espacioLg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppTheme.anchoContenido,
              ),
              child: Tarjeta(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Inicio de funcionario',
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    const SizedBox(height: AppTheme.espacioMd),
                    const Text(
                      'Acceso temporal como usuario genérico. Las funcionalidades de este rol estarán disponibles próximamente.',
                    ),
                    const SizedBox(height: AppTheme.espacioLg),
                    TextButton.icon(
                      onPressed: () => context.goNamed(RutaApp.inicio.name),
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('Volver al inicio público'),
                    ),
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
