import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/repositories/resumen_admin_repo.dart';
import '../../../data/services/sesion_actual.dart';
import '../../componentes/panel/inicio_panel.dart';
import '../../estilos/app_theme.dart';
import '../navegacion/seccion_admin.dart';
import '../../../l10n/idioma_app.dart';

/// Inicio del administrador: título, indicadores con los totales del
/// sistema y una tarjeta por módulo («Acceder →»).
class InicioAdminView extends StatefulWidget {
  const InicioAdminView({super.key, this.repositorio, this.sesion});

  /// Inyección para tests; por defecto lee los totales del backend.
  final ResumenAdminRepository? repositorio;
  final SesionActual? sesion;

  static String get titulo => textosActuales.admInicioTitulo;
  static String get subtitulo => textosActuales.medInicioSubtitulo;

  /// Valor que se muestra mientras carga o si un total no está disponible.
  static const sinValor = InicioPanel.sinValor;

  @override
  State<InicioAdminView> createState() => _InicioAdminViewState();
}

/// Módulos del inicio, en el orden del mockup, con su icono y color.
const _modulos = <(SeccionAdmin, IconData, Color)>[
  (
    SeccionAdmin.altaConsultorios,
    Icons.apartment_outlined,
    AppTheme.azulModuloAdmin,
  ),
  (
    SeccionAdmin.altaPacientes,
    Icons.person_add_alt_outlined,
    AppTheme.azulModuloAdmin,
  ),
  (
    SeccionAdmin.listadoEspecialidades,
    Icons.medical_services_outlined,
    AppTheme.verdeAzuladoModuloAdmin,
  ),
  (
    SeccionAdmin.altaEspecialidades,
    Icons.assignment_outlined,
    AppTheme.verdeAzuladoModuloAdmin,
  ),
  (
    SeccionAdmin.altaUsuarios,
    Icons.badge_outlined,
    AppTheme.verdeAzuladoModuloAdmin,
  ),
  (
    SeccionAdmin.listadoUsuarios,
    Icons.list_alt_outlined,
    AppTheme.azulMarinoModuloAdmin,
  ),
  (
    SeccionAdmin.listadoConsultorios,
    Icons.meeting_room_outlined,
    AppTheme.azulModuloAdmin,
  ),
  (
    SeccionAdmin.estadisticas,
    Icons.bar_chart_outlined,
    AppTheme.verdeAzuladoModuloAdmin,
  ),
  (
    SeccionAdmin.auditoria,
    Icons.history_outlined,
    AppTheme.azulModuloAdmin,
  ),
  (
    SeccionAdmin.novedades,
    Icons.campaign_outlined,
    AppTheme.azulMarinoModuloAdmin,
  ),
];

class _InicioAdminViewState extends State<InicioAdminView> {
  ResumenAdmin? _resumen;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final repositorio =
        widget.repositorio ??
        crearResumenAdminRepository(sesion: widget.sesion);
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
      titulo: InicioAdminView.titulo,
      subtitulo: InicioAdminView.subtitulo,
      indicadores: [
        IndicadorPanel(
          icono: Icons.groups_outlined,
          etiqueta: textosActuales.admPacientesRegistrados,
          valor: InicioPanel.formatear(resumen?.pacientes),
          fondoIcono: AppTheme.verdeAzuladoSuave,
          colorIcono: AppTheme.verdeAzuladoModuloAdmin,
        ),
        IndicadorPanel(
          icono: Icons.domain_outlined,
          etiqueta: textosActuales.admConsultoriosActivos,
          valor: InicioPanel.formatear(resumen?.consultorios),
          fondoIcono: AppTheme.verdeAzuladoSuave,
          colorIcono: AppTheme.verdeAzuladoModuloAdmin,
        ),
        IndicadorPanel(
          icono: Icons.layers_outlined,
          etiqueta: textosActuales.medEspecialidades,
          valor: InicioPanel.formatear(resumen?.especialidades),
          fondoIcono: AppTheme.paleta(context).fondoControl,
          colorIcono: AppTheme.azulMarinoModuloAdmin,
        ),
        IndicadorPanel(
          icono: Icons.manage_accounts_outlined,
          etiqueta: textosActuales.admUsuariosSistema,
          valor: InicioPanel.formatear(resumen?.usuarios),
          fondoIcono: AppTheme.paleta(context).fondoControl,
          colorIcono: AppTheme.azulMarinoModuloAdmin,
        ),
      ],
      modulos: [
        for (final (seccion, icono, color) in _modulos)
          TarjetaModuloPanel(
            key: ValueKey('admin-modulo-${seccion.name}'),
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
