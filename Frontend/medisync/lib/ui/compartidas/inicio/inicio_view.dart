import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/ruta_app.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import '../../paciente/registrarse/registro_view.dart';
import '../iniciar_sesion/iniciar_sesion_view.dart';
import '../componentes/navbar_publica.dart';

class InicioView extends StatelessWidget {
  const InicioView({super.key, this.onSeleccionar});

  final ValueChanged<SeccionPublica>? onSeleccionar;

  static const _novedades = [
    (
      titulo: 'Bienvenido a mediSync',
      descripcion: 'Tu espacio de gestión de salud.',
    ),
    (
      titulo: 'Reservas desde un solo lugar',
      descripcion: 'Próximamente podrás consultar la disponibilidad y reservar tus órdenes.',
    ),
    (
      titulo: 'Tu información de salud',
      descripcion:
          'Estamos preparando el acceso a tu historia clínica y tus consultas.',
    ),
  ];

  void _abrirAcceso(BuildContext context, SeccionPublica seccion) {
    final seleccionar = onSeleccionar;
    if (seleccionar != null) {
      seleccionar(seccion);
      return;
    }

    switch (seccion) {
      case SeccionPublica.iniciarSesion:
        mostrarIniciarSesion(context);
      case SeccionPublica.registrarse:
        mostrarRegistro(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Scaffold(
      appBar: NavbarPublica(
        onSeleccionar: (seccion) => _abrirAcceso(context, seccion),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppTheme.anchoContenido,
            ),
            child: ListView.separated(
              padding: const EdgeInsets.all(AppTheme.espacioLg),
              itemCount: _novedades.length + 1,
              separatorBuilder: (context, index) =>
                  const SizedBox(height: AppTheme.espacioMd),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Novedades', style: tema.textTheme.headlineLarge),
                      const SizedBox(height: AppTheme.espacioSm),
                      Text(
                        'Noticias y próximas funcionalidades de mediSync.',
                        style: tema.textTheme.bodyLarge,
                      ),
                      const SizedBox(height: AppTheme.espacioSm),
                      const Text('Contenido de ejemplo'),
                      const SizedBox(height: AppTheme.espacioLg),
                      // Acceso temporal: retirar este bloque al conectar la sesión.
                      Tarjeta(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Acceso temporal por rol',
                              style: tema.textTheme.titleLarge,
                            ),
                            const SizedBox(height: AppTheme.espacioSm),
                            const Text(
                              'Explorá los inicios sin iniciar sesión.',
                            ),
                            const SizedBox(height: AppTheme.espacioMd),
                            Wrap(
                              spacing: AppTheme.espacioSm,
                              runSpacing: AppTheme.espacioSm,
                              children: [
                                for (final acceso in const [
                                  (texto: 'Paciente', ruta: RutaApp.paciente),
                                  (texto: 'Médico', ruta: RutaApp.medico),
                                  (
                                    texto: 'Funcionario',
                                    ruta: RutaApp.funcionario,
                                  ),
                                  (
                                    texto: 'Administrador',
                                    ruta: RutaApp.administrador,
                                  ),
                                ])
                                  OutlinedButton(
                                    onPressed: () =>
                                        context.goNamed(acceso.ruta.name),
                                    child: Text(acceso.texto),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                }

                final novedad = _novedades[index - 1];
                return Tarjeta(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(novedad.titulo, style: tema.textTheme.titleLarge),
                      const SizedBox(height: AppTheme.espacioSm),
                      Text(
                        novedad.descripcion,
                        style: tema.textTheme.bodyLarge,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
