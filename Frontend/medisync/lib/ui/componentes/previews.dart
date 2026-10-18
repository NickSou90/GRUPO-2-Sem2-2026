import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';

import '../../app.dart';
import '../estilos/app_theme.dart';
import 'barra_navegacion.dart';
import 'boton_principal.dart';
import 'campo_formulario.dart';
import 'tarjeta.dart';

@Preview(name: 'Inicio móvil', group: 'mediSync', size: Size(390, 844))
@Preview(name: 'Inicio escritorio', group: 'mediSync', size: Size(1280, 800))
Widget inicioPreview() => const MediSyncApp();

@Preview(name: 'Formulario compartido', group: 'mediSync', size: Size(390, 500))
Widget formularioPreview() {
  return MaterialApp(
    theme: AppTheme.claro,
    home: Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(AppTheme.espacioMd),
        child: Tarjeta(
          child: Form(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const CampoFormulario(
                  etiqueta: 'Correo electrónico',
                  keyboardType: TextInputType.emailAddress,
                  icono: Icons.email_outlined,
                ),
                const SizedBox(height: AppTheme.espacioMd),
                BotonPrincipal(texto: 'Continuar', onPressed: () {}),
                const SizedBox(height: AppTheme.espacioMd),
                const BotonPrincipal(
                  texto: 'Guardando',
                  cargando: true,
                  onPressed: null,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

@Preview(name: 'Navegación móvil', group: 'mediSync', size: Size(390, 200))
@Preview(
  name: 'Navegación escritorio',
  group: 'mediSync',
  size: Size(1280, 200),
)
Widget navegacionPreview() {
  return MaterialApp(
    theme: AppTheme.claro,
    home: Scaffold(
      appBar: BarraNavegacion(
        opciones: [
          OpcionNavegacion(
            texto: 'Inicio',
            seleccionada: true,
            onSeleccionar: () {},
          ),
          OpcionNavegacion(texto: 'Agenda', onSeleccionar: () {}),
          OpcionNavegacion(texto: 'Historia clínica', onSeleccionar: () {}),
        ],
      ),
    ),
  );
}
