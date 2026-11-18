import 'package:flutter/material.dart';

import '../../../componentes/mostrar_al_aparecer.dart';
import '../../../estilos/app_theme.dart';

/// Alerta de error del login — mock-up F1 (`alert-danger`): fondo tenue
/// `AppTheme.peligroSuave` + texto `AppTheme.peligro`. Recibe SOLO mensajes
/// en español (el `detail` del backend o los textos de §5.1).
class BannerErrorSesion extends StatelessWidget {
  const BannerErrorSesion({super.key, required this.mensaje});

  final String mensaje;

  @override
  Widget build(BuildContext context) {
    // Aparece al enviar el formulario: la pantalla se desplaza hasta él.
    return MostrarAlAparecer(clave: mensaje, child: _contenido());
  }

  Widget _contenido() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.espacioMd,
        vertical: AppTheme.espacioSm,
      ),
      decoration: BoxDecoration(
        color: AppTheme.peligroSuave,
        borderRadius: BorderRadius.circular(AppTheme.radioCampo),
      ),
      child: Text(
        mensaje,
        style: const TextStyle(fontSize: 13, color: AppTheme.peligro),
      ),
    );
  }
}
