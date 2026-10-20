import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/ruta_app.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import '../componentes/navbar_paciente.dart';

class InicioPacienteView extends StatelessWidget {
  const InicioPacienteView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const NavbarPaciente(),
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
                      'Inicio de paciente',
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
