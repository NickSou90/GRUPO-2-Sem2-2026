import 'package:flutter/material.dart';
import '../../../estilos/app_theme.dart';
import '../../../../l10n/idioma_app.dart';

/// Un acceso rápido del mock-up (chip por rol con credenciales DE PRUEBA).
/// Los datos viven FUERA del widget (decisión D-FE1, §10): puro visual.
class AccesoRapidoItem {
  const AccesoRapidoItem({
    required this.etiqueta,
    required this.icono,
    required this.correo,
    required this.clave,
  });

  final String etiqueta;
  final IconData icono;
  final String correo;
  final String clave;
}

/// «Acceso rápido de prueba:» + fila de chips — estilo `.role-chip` del
/// mock-up: píldora con borde, fondo `primarioSuave` y texto `primario`.
class ChipsAccesoRapido extends StatelessWidget {
  const ChipsAccesoRapido({
    super.key,
    required this.accesos,
    required this.onSeleccionar,
  });

  final List<AccesoRapidoItem> accesos;
  final ValueChanged<AccesoRapidoItem> onSeleccionar;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
         Text(
          context.textos.loginAccesoRapido,
          style: TextStyle(fontSize: 12, color: AppTheme.paleta(context).textoAtenuado),
        ),
        const SizedBox(height: AppTheme.espacioXs),
        Wrap(
          spacing: AppTheme.espacioXs,
          runSpacing: AppTheme.espacioXs,
          children: [
            for (final acceso in accesos)
              ActionChip(
                avatar: Icon(acceso.icono, size: 16, color: AppTheme.paleta(context).primario),
                label: Text(
                  acceso.etiqueta,
                  style:  TextStyle(fontSize: 12, color: AppTheme.paleta(context).primario),
                ),
                backgroundColor: AppTheme.paleta(context).primarioSuave,
                side:  BorderSide(color: AppTheme.paleta(context).borde),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radioCampo),
                ),
                onPressed: () => onSeleccionar(acceso),
              ),
          ],
        ),
      ],
    );
  }
}
