import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';

import '../../../estilos/app_theme.dart';

/// Muestra la preferencia de correo del paciente en lectura o edición.
class PreferenciaCorreo extends StatelessWidget {
  const PreferenciaCorreo({
    super.key,
    required this.habilitada,
    this.editando = false,
    this.onChanged,
  });

  final bool habilitada;
  final bool editando;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppTheme.espacioMd),
    decoration: BoxDecoration(
      color: AppTheme.paleta(context).fondoCaja,
      border: Border.all(color: AppTheme.paleta(context).borde),
      borderRadius: BorderRadius.circular(AppTheme.radio),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Recibir notificaciones por correo electrónico',
                style: AppTheme.etiquetaCampo,
              ),
            ),
            const SizedBox(width: AppTheme.espacioSm),
            Switch(
              key: const Key('campo-perfil-notificaciones-email'),
              value: habilitada,
              thumbColor: WidgetStateProperty.resolveWith(
                (estados) => estados.contains(WidgetState.disabled)
                    ? AppTheme.paleta(context).fondoControl
                    : AppTheme.paleta(context).superficie,
              ),
              trackColor: WidgetStateProperty.resolveWith(
                (estados) => estados.contains(WidgetState.disabled)
                    ? AppTheme.trackInactivo
                    : habilitada
                    ? AppTheme.paleta(context).primario
                    : AppTheme.trackInactivo,
              ),
              trackOutlineColor: const WidgetStatePropertyAll(
                AppTheme.transparente,
              ),
              onChanged: editando ? onChanged : null,
            ),
          ],
        ),
        const SizedBox(height: AppTheme.espacioXs),
        const Text(
          'Avisos de consultas disponibles, pases y recordatorios. '
          'Los correos de acceso y recuperación de cuenta seguirán llegando.',
          style: AppTheme.textoAyudaCampo,
        ),
      ],
    ),
  );
}

@Preview(name: 'Preferencia de correo · móvil', size: Size(320, 300))
@Preview(name: 'Preferencia de correo · escritorio', size: Size(600, 240))
Widget preferenciaCorreoPreview() {
  var habilitada = true;
  return MaterialApp(
    theme: AppTheme.claro,
    home: Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.espacioMd),
        child: StatefulBuilder(
          builder: (context, setState) => PreferenciaCorreo(
            habilitada: habilitada,
            editando: true,
            onChanged: (valor) => setState(() => habilitada = valor),
          ),
        ),
      ),
    ),
  );
}
