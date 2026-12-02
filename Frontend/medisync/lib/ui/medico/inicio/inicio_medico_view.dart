import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/repositories/resumen_medico_repo.dart';
import '../../../data/services/sesion_actual.dart';
import '../../componentes/panel/inicio_panel.dart';
import '../../estilos/app_theme.dart';
import '../componentes/navbar_medico.dart';

/// Inicio del médico: mismo diseño que los del administrador y el
/// funcionario, con los totales de sus turnos y reservas, y una tarjeta por
/// módulo («Acceder →»).
class InicioMedicoView extends StatefulWidget {
  const InicioMedicoView({super.key, this.repositorio, this.sesion});

  /// Inyección para tests; por defecto lee los totales del backend.
  final ResumenMedicoRepository? repositorio;
  final SesionActual? sesion;

  static const titulo = 'Inicio de médico';
  static const subtitulo = 'Módulos y funciones disponibles';

  @override
  State<InicioMedicoView> createState() => _InicioMedicoViewState();
}

/// Módulos del inicio con su color.
const _modulos = <(SeccionMedico, Color)>[
  (SeccionMedico.turnos, AppTheme.azulModuloAdmin),
  (SeccionMedico.crearConsulta, AppTheme.azulMarinoModuloAdmin),
  (SeccionMedico.otorgarPase, AppTheme.verdeAzuladoModuloAdmin),
  (SeccionMedico.novedades, AppTheme.azulMarinoModuloAdmin),
];

class _InicioMedicoViewState extends State<InicioMedicoView> {
  ResumenMedico? _resumen;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final repositorio =
        widget.repositorio ??
        crearResumenMedicoRepository(sesion: widget.sesion);
    try {
      final resumen = await repositorio.obtener();
      if (mounted) setState(() => _resumen = resumen);
    } catch (_) {
      // Sin totales: los indicadores quedan con «—».
    }
  }

  @override
  Widget build(BuildContext context) {
    final resumen = _resumen;
    return InicioPanel(
      titulo: InicioMedicoView.titulo,
      subtitulo: InicioMedicoView.subtitulo,
      indicadores: [
        IndicadorPanel(
          icono: Icons.calendar_month_outlined,
          etiqueta: 'Turnos Asignados:',
          valor: InicioPanel.formatear(resumen?.turnosAsignados),
          fondoIcono: AppTheme.verdeAzuladoSuave,
          colorIcono: AppTheme.verdeAzuladoModuloAdmin,
        ),
        IndicadorPanel(
          icono: Icons.event_available_outlined,
          etiqueta: 'Turnos Habilitados:',
          valor: InicioPanel.formatear(resumen?.turnosHabilitados),
          fondoIcono: AppTheme.verdeAzuladoSuave,
          colorIcono: AppTheme.verdeAzuladoModuloAdmin,
        ),
        IndicadorPanel(
          icono: Icons.today_outlined,
          etiqueta: 'Turnos de Hoy:',
          valor: InicioPanel.formatear(resumen?.turnosHoy),
          fondoIcono: AppTheme.paleta(context).fondoControl,
          colorIcono: AppTheme.azulMarinoModuloAdmin,
        ),
        IndicadorPanel(
          icono: Icons.groups_outlined,
          etiqueta: 'Reservas Activas:',
          valor: InicioPanel.formatear(resumen?.reservasActivas),
          fondoIcono: AppTheme.paleta(context).fondoControl,
          colorIcono: AppTheme.azulMarinoModuloAdmin,
        ),
      ],
      modulos: [
        for (final (seccion, color) in _modulos)
          TarjetaModuloPanel(
            key: ValueKey('acceso-medico-${seccion.name}'),
            titulo: seccion.texto,
            descripcion: seccion.descripcion,
            icono: seccion.icono,
            color: color,
            onAcceder: () => context.goNamed(seccion.ruta.name),
          ),
      ],
    );
  }
}
