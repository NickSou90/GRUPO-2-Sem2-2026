import 'package:flutter/material.dart';

import '../../../../estilos/app_theme.dart';
import '../textos_iniciar_sesion_movil.dart';
import '../../../../../l10n/idioma_app.dart';

/// DECISIÓN DE PUERTO (plan móvil 1, M3): las chips de acceso rápido son un
/// PORT (copia 1:1) de `lib/ui/compartidas/iniciar_sesion/componentes/
/// chips_acceso_rapido.dart` de la web (clase `AccesoRapidoItem` +
/// `ChipsAccesoRapido`). Se copia a la carpeta móvil por dos motivos:
/// ① ES MÓVIL-ONLY — la web no debe registrar ninguna modificación (su
/// componente queda intacto en carpeta compartida, sin usarse en web desde
/// el pop-up upstream), y ② el rótulo `Acceso rápido de prueba:` pasa por la
/// clase de textos móvil (nada hardcodeado en vistas).
/// Cuando la web vuelva a necesitar chips, resta su componente sin drama.

/// Un acceso rápido del mock-up (chip por credencial DE PRUEBA).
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
          TextosIniciarSesionMovil.tituloAccesoRapido,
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

/// Credenciales demo del login móvil (mock `Iniciar_Sesion` + familia de
/// errores de `SesionRepoDemo`, que dirige por el PREFIJO del correo):
/// los 4 chips de rol del mock + los 3 prefijos de error del repo demo.
/// ES MÓVIL-ONLY: no se toca nada en la web.
List<AccesoRapidoItem> get accesosRapidoDemo => [
  AccesoRapidoItem(
    etiqueta: textosActuales.rolPaciente,
    icono: Icons.person_outline,
    correo: 'paciente@medisync.com',
    clave: '123',
  ),
  AccesoRapidoItem(
    etiqueta: textosActuales.rolMedico,
    icono: Icons.medical_services_outlined,
    correo: 'medico@medisync.com',
    clave: '123',
  ),
  AccesoRapidoItem(
    etiqueta: textosActuales.rolFuncionario,
    icono: Icons.badge_outlined,
    correo: 'funcionario@medisync.com',
    clave: '123',
  ),
  AccesoRapidoItem(
    etiqueta: 'Admin',
    icono: Icons.admin_panel_settings_outlined,
    // El repo demo mapea por prefijo: `administrador@…` → ADMINISTRADOR.
    correo: 'administrador@medisync.com',
    clave: '123',
  ),
  AccesoRapidoItem(
    etiqueta: textosActuales.pacDemoErrorCredenciales,
    icono: Icons.error_outline,
    correo: 'error@medisync.com',
    clave: '123',
  ),
  AccesoRapidoItem(
    etiqueta: textosActuales.pacDemoCuentaSinActivar,
    icono: Icons.no_accounts,
    correo: 'error-bloqueo@medisync.com',
    clave: '123',
  ),
  AccesoRapidoItem(
    etiqueta: textosActuales.pacDemoFallaServicio,
    icono: Icons.cloud_off,
    correo: 'falla-servicio@medisync.com',
    clave: '123',
  ),
];
