import 'package:flutter/material.dart';
import '../../../estilos/app_theme.dart';
import '../textos_iniciar_sesion.dart';

/// Bloque inferior del mock-up: «¿Olvidaste tu contraseña?» (derecha, sobre
/// el botón) y pie «¿Todavía no tienes cuenta? Registrate» (centrado).
class EnlacesAyudaLogin extends StatelessWidget {
  const EnlacesAyudaLogin({super.key, this.onOlvidePassword, this.onRegistrarse});

  final VoidCallback? onOlvidePassword;
  final VoidCallback? onRegistrarse;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: onOlvidePassword,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              textStyle: const TextStyle(
                fontSize: 14,
                color: AppTheme.primario,
                fontWeight: FontWeight.w500,
              ),
            ),
            child: Text(TextosIniciarSesion.olvidePassword),
          ),
        ),
        const SizedBox(height: AppTheme.espacioLg),
        Text.rich(
          TextSpan(
            style: const TextStyle(
              fontSize: 14,
              color: AppTheme.textoSecundario,
            ),
            children: [
              TextSpan(text: '${TextosIniciarSesion.pieRegistro} '),
              WidgetSpan(
                child: GestureDetector(
                  onTap: onRegistrarse,
                  child: Text(
                    TextosIniciarSesion.accionRegistro,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppTheme.primario,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
