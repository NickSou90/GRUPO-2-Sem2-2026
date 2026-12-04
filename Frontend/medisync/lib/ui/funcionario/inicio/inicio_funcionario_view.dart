import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/repositories/resumen_funcionario_repo.dart';
import '../../../data/repositories/turno_repo.dart';
import '../../../data/services/sesion_actual.dart';
import '../../componentes/panel/inicio_panel.dart';
import '../../estilos/app_theme.dart';
import '../componentes/navbar_funcionario.dart';
import '../../../l10n/idioma_app.dart';

/// Inicio del funcionario: mismo diseño que el del administrador, con los
/// totales de consultorios, turnos y órdenes por emitir, y una tarjeta por
/// módulo («Acceder →»).
class InicioFuncionarioView extends StatefulWidget {
  const InicioFuncionarioView({
    super.key,
    this.repositorio,
    this.repositorioTurnos,
    this.sesion,
  });

  /// Inyección para tests; por defecto lee los totales del backend.
  final ResumenFuncionarioRepository? repositorio;

  /// Repo de turnos del shell (el mismo que usan los demás módulos).
  final TurnoRepo? repositorioTurnos;
  final SesionActual? sesion;

  static String get titulo => textosActuales.funInicioTitulo;
  static String get subtitulo => textosActuales.medInicioSubtitulo;

  @override
  State<InicioFuncionarioView> createState() => _InicioFuncionarioViewState();
}

/// Módulos del inicio con su icono y color.
const _modulos = <(SeccionFuncionario, IconData, Color)>[
  (
    SeccionFuncionario.altaTurno,
    Icons.edit_calendar_outlined,
    AppTheme.azulModuloAdmin,
  ),
  (
    SeccionFuncionario.suspenderTurno,
    Icons.event_busy_outlined,
    AppTheme.verdeAzuladoModuloAdmin,
  ),
  (
    SeccionFuncionario.habilitarTurno,
    Icons.event_available_outlined,
    AppTheme.verdeAzuladoModuloAdmin,
  ),
  (
    SeccionFuncionario.turnosConsultorio,
    Icons.meeting_room_outlined,
    AppTheme.azulModuloAdmin,
  ),
  (
    SeccionFuncionario.emitirOrden,
    Icons.receipt_long_outlined,
    AppTheme.azulMarinoModuloAdmin,
  ),
  (
    SeccionFuncionario.novedades,
    Icons.campaign_outlined,
    AppTheme.azulMarinoModuloAdmin,
  ),
];

class _InicioFuncionarioViewState extends State<InicioFuncionarioView> {
  ResumenFuncionario? _resumen;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final repositorio =
        widget.repositorio ??
        crearResumenFuncionarioRepository(
          turnos: widget.repositorioTurnos,
          sesion: widget.sesion,
        );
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
      titulo: InicioFuncionarioView.titulo,
      subtitulo: InicioFuncionarioView.subtitulo,
      indicadores: [
        IndicadorPanel(
          icono: Icons.domain_outlined,
          etiqueta: textosActuales.funConsultorios,
          valor: InicioPanel.formatear(resumen?.consultorios),
          fondoIcono: AppTheme.verdeAzuladoSuave,
          colorIcono: AppTheme.verdeAzuladoModuloAdmin,
        ),
        IndicadorPanel(
          icono: Icons.event_available_outlined,
          etiqueta: textosActuales.medTurnosHabilitados,
          valor: InicioPanel.formatear(resumen?.turnosHabilitados),
          fondoIcono: AppTheme.verdeAzuladoSuave,
          colorIcono: AppTheme.verdeAzuladoModuloAdmin,
        ),
        IndicadorPanel(
          icono: Icons.event_busy_outlined,
          etiqueta: textosActuales.funTurnosSuspendidos,
          valor: InicioPanel.formatear(resumen?.turnosSuspendidos),
          fondoIcono: AppTheme.paleta(context).fondoControl,
          colorIcono: AppTheme.azulMarinoModuloAdmin,
        ),
        IndicadorPanel(
          icono: Icons.receipt_long_outlined,
          etiqueta: textosActuales.funOrdenesPorEmitir,
          valor: InicioPanel.formatear(resumen?.ordenesPorEmitir),
          fondoIcono: AppTheme.paleta(context).fondoControl,
          colorIcono: AppTheme.azulMarinoModuloAdmin,
        ),
      ],
      modulos: [
        for (final (seccion, icono, color) in _modulos)
          TarjetaModuloPanel(
            key: ValueKey('funcionario-modulo-${seccion.name}'),
            titulo: seccion.texto,
            descripcion: seccion.descripcion,
            icono: icono,
            color: color,
            onAcceder: () => context.goNamed(seccion.ruta.name),
          ),
      ],
    );
  }
}
