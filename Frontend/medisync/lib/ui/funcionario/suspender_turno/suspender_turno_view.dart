import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/ruta_app.dart';
import '../../../data/repositories/turno_repo.dart';
import '../../../data/repositories/turno_repo_http.dart';
import '../../../data/services/api_client.dart';
import '../../../data/services/sesion_actual.dart';
import '../../../domain/models/turno.dart';
import '../../componentes/banner_mensaje.dart';
import '../../componentes/campo_formulario.dart';
import '../../componentes/campo_selector.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import 'componentes/dialogo_habilitacion.dart';
import 'componentes/dialogo_suspension.dart';
import 'componentes/tarjeta_turno.dart';
import 'suspender_turno_view_model.dart';

/// Pantalla del CU 4.2 «Suspender turno» (mock-up `Suspender_Turno`):
/// listado de turnos de atención con búsqueda por médico o especialidad,
/// badge por estado y acceso a la suspensión en dos pasos (turnos
/// `HABILITADO`) y a la habilitación (turnos `SUSPENDIDO_*`).
class SuspenderTurnoView extends StatefulWidget {
  const SuspenderTurnoView({super.key, this.repo, this.sesion});

  /// Punto de inyección para tests; la aplicación usa el backend HTTP.
  final TurnoRepo? repo;
  final SesionActual? sesion;

  @override
  State<SuspenderTurnoView> createState() => _SuspenderTurnoViewState();
}

class _SuspenderTurnoViewState extends State<SuspenderTurnoView> {
  late final SuspenderTurnoViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    final repositorio =
        widget.repo ??
        TurnoRepoHttp(
          ApiClient(
            tokenProvider: TokenProviderSesion(widget.sesion ?? SesionActual()),
          ),
        );
    _viewModel = SuspenderTurnoViewModel(repositorio);
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  void _abrirDialogoSuspension(Turno turno) {
    _viewModel.seleccionarTurno(turno);
    DialogoSuspension.mostrar(context, turno, _viewModel);
  }

  void _abrirDialogoHabilitacion(Turno turno) {
    _viewModel.seleccionarTurno(turno);
    DialogoHabilitacion.mostrar(context, turno, _viewModel);
  }

  // El shell de funcionario (`rutas_roles.dart`) aporta el `Scaffold` con
  // la `NavbarFuncionario` y el `SafeArea`: esta vista es sólo el cuerpo
  // del shell (arquitectura de navegación de `origin/Frontend`).
  @override
  Widget build(BuildContext context) {
    final temas = Theme.of(context).textTheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.espacioLg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppTheme.anchoContenido),
          child: ListenableBuilder(
            listenable: _viewModel,
            builder: (context, _) {
              // Spinner solo en el primer build (recargas posteriores con
              // listado en pantalla no lo muestran, como el mock-up).
              if (_viewModel.cargando && _viewModel.turnos.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }

              final turnos = _viewModel.turnosFiltrados;
              final banner = _viewModel.banner;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Funcionario · Atención semanal',
                    style: TextStyle(
                      color: AppTheme.primario,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: AppTheme.espacioSm),
                  Text('Suspender turno', style: temas.headlineLarge),
                  const SizedBox(height: AppTheme.espacioMd),
                  if (banner != null) ...[
                    BannerMensaje(
                      tipo: banner.tipo == TipoAviso.exito
                          ? TipoBanner.exito
                          : TipoBanner.error,
                      texto: banner.texto,
                    ),
                    const SizedBox(height: AppTheme.espacioMd),
                  ],
                  Text(
                    'Consulta los turnos semanales y programa una '
                    'suspensión temporal o permanente.',
                    style: temas.bodyMedium,
                  ),
                  const SizedBox(height: AppTheme.espacioMd),
                  Tarjeta(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Encabezado de la tarjeta: en ancho angosto (<420px,
                        // regla 5 de AGENTS.md) el botón se apila bajo el
                        // título para no desbordar el RenderFlex.
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final boton = OutlinedButton.icon(
                              onPressed: () => context.goNamed(
                                RutaApp.funcionarioAltaTurno.name,
                              ),
                              icon: const Icon(Icons.add_circle_outline),
                              label: const Text('Alta de turno'),
                            );
                            if (constraints.maxWidth < 420) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: AppTheme.espacioSm,
                                children: [
                                  Text(
                                    'Turnos de atención',
                                    style: temas.titleLarge,
                                  ),
                                  boton,
                                ],
                              );
                            }
                            return Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Turnos de atención',
                                    style: temas.titleLarge,
                                  ),
                                ),
                                const SizedBox(width: AppTheme.espacioMd),
                                boton,
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: AppTheme.espacioMd),
                        CampoFormulario(
                          etiqueta: 'Buscar médico o especialidad',
                          // `CampoFormulario` no expone placeholder: el
                          // hint del mock va como texto de ayuda.
                          ayuda: 'Escribe un nombre o especialidad...',
                          icono: Icons.search,
                          onChanged: _viewModel.buscar,
                        ),
                        const SizedBox(height: AppTheme.espacioMd),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final anchoCampo = constraints.maxWidth < 600
                                ? constraints.maxWidth
                                : (constraints.maxWidth - AppTheme.espacioMd) /
                                      2;
                            return Wrap(
                              spacing: AppTheme.espacioMd,
                              runSpacing: AppTheme.espacioSm,
                              children: [
                                SizedBox(
                                  width: anchoCampo,
                                  child: CampoSelector<DiaSemana?>(
                                    etiqueta: 'Día de la semana',
                                    textoVacio: 'Todos los días',
                                    valor: _viewModel.diaFiltro,
                                    items: [
                                      const OpcionSelector<DiaSemana?>(
                                        null,
                                        'Todos los días',
                                      ),
                                      for (final dia in DiaSemana.values)
                                        OpcionSelector<DiaSemana?>(
                                          dia,
                                          dia.etiqueta,
                                        ),
                                    ],
                                    onChanged: _viewModel.filtrarPorDia,
                                  ),
                                ),
                                SizedBox(
                                  width: anchoCampo,
                                  child: CampoSelector<EstadoTurno?>(
                                    etiqueta: 'Estado del turno',
                                    textoVacio: 'Todos los estados',
                                    valor: _viewModel.estadoFiltro,
                                    items: [
                                      const OpcionSelector<EstadoTurno?>(
                                        null,
                                        'Todos los estados',
                                      ),
                                      for (final estado in EstadoTurno.values)
                                        OpcionSelector<EstadoTurno?>(
                                          estado,
                                          estado.etiqueta,
                                        ),
                                    ],
                                    onChanged: _viewModel.filtrarPorEstado,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppTheme.espacioMd),
                  Text(
                    '${turnos.length} turno(s) de atención',
                    style: temas.bodyMedium,
                  ),
                  const SizedBox(height: AppTheme.espacioMd),
                  if (turnos.isEmpty)
                    Tarjeta(
                      child: Center(
                        child: Text(
                          'No hay turnos que coincidan con tu búsqueda.',
                          style: temas.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  else
                    Column(
                      spacing: AppTheme.espacioMd,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final turno in turnos)
                          TarjetaTurno(
                            turno: turno,
                            nombreMedico: _viewModel.nombreMedicoDe(turno),
                            urlFotoMedico: _viewModel.urlFotoMedicoDe(turno),
                            textoEspecialidad: _viewModel.textoEspecialidadDe(
                              turno,
                            ),
                            textoConsultorio: _viewModel.textoConsultorioDe(
                              turno,
                            ),
                            onSuspender: _abrirDialogoSuspension,
                            onHabilitar: _abrirDialogoHabilitacion,
                          ),
                      ],
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
