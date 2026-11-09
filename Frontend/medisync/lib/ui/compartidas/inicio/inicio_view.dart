import 'package:flutter/material.dart';

import '../../../data/services/sesion_actual.dart';
import '../../estilos/app_theme.dart';
import '../../paciente/registrarse/registro_view.dart';
import '../componentes/navbar_publica.dart';
import '../iniciar_sesion/iniciar_sesion_view.dart';
import '../novedades/lista_novedades.dart';
import '../novedades/novedades_view_model.dart';

class InicioView extends StatelessWidget {
  const InicioView({
    super.key,
    this.onSeleccionar,
    this.novedades,
    this.sesion,
  });

  final ValueChanged<SeccionPublica>? onSeleccionar;
  final NovedadesViewModel? novedades;

  /// CU 1.1: sesión del app entregada al pop-up de iniciar sesión (§7.5);
  /// `null` en tests/demos (el pop-up corre con el repo demo).
  final SesionActual? sesion;

  void _abrirAcceso(BuildContext context, SeccionPublica seccion) {
    final seleccionar = onSeleccionar;
    if (seleccionar != null) {
      seleccionar(seccion);
      return;
    }

    switch (seccion) {
      case SeccionPublica.iniciarSesion:
        mostrarIniciarSesion(context, sesion: sesion);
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
              itemCount: 2,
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
                        'Noticias de la institución.',
                        style: tema.textTheme.bodyLarge,
                      ),
                      const SizedBox(height: AppTheme.espacioLg),
                    ],
                  );
                }

                return ListaNovedades(modelo: novedades);
              },
            ),
          ),
        ),
      ),
    );
  }
}
