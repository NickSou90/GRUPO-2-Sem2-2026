import 'package:flutter/material.dart';

import '../estilos/app_theme.dart';

class AccionesUsuario extends StatelessWidget {
  const AccionesUsuario({
    super.key,
    required this.nombre,
    this.onVerPerfil,
    this.onCerrarSesion,
  });

  final String nombre;
  final VoidCallback? onVerPerfil;
  final VoidCallback? onCerrarSesion;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Tooltip(
        message: 'Ver mi perfil',
        child: TextButton(
          onPressed: onVerPerfil,
          style: TextButton.styleFrom(
            foregroundColor: AppTheme.primario,
            textStyle: AppTheme.textoNavegacion,
          ),
          child: Text(nombre),
        ),
      ),
      IconButton(
        tooltip: 'Cerrar sesión',
        onPressed: onCerrarSesion,
        icon: const Icon(Icons.logout),
      ),
    ],
  );
}
