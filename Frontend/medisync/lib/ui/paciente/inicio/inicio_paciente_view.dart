import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/repositories/consultas_repo.dart';
import '../../../data/repositories/datos_demo_paciente.dart';
import '../../../data/repositories/pase_repo.dart';
import '../../../domain/models/pase_paciente.dart';
import '../../../domain/models/reserva.dart';
import '../../../routing/ruta_app.dart';
import '../../componentes/avatar_usuario.dart';
import '../../componentes/panel/inicio_panel.dart';
import '../../componentes/tarjeta.dart';
import '../../compartidas/novedades/novedades_view_model.dart';
import '../../estilos/app_theme.dart';
import '../componentes/navbar_paciente.dart';
import '../movil/inicio/inicio_paciente_movil_view_model.dart';
import '../movil/presentacion_reserva.dart';
import '../movil/reservar_orden/componentes/fechas_es.dart';
import '../pases/aviso_pases_por_vencer.dart';
import '../pases/mis_pases_view_model.dart';
import '../reservas/componentes/insignia_estado_reserva.dart';
import '../../../l10n/idioma_app.dart';
import '../../../l10n/fechas.dart' show fechaConDia;

/// Portal de ESCRITORIO del paciente (RF-06 + fase web RF-10/M5): tarjeta
/// «Próxima consulta» hidratada con el MISMO `InicioPacienteMovilViewModel`
/// del portal móvil (D8 del plan web: misma semántica de segmentación —
/// primera de las próximas = RESERVADO ∧ fecha ≥ hoy, ASC; `ApiError`
/// degrada a estado vacío sin bloquear el portal). La tarjeta consume
/// `VistaReserva` (nombres por contexto, código `MS-<id>`): el modelo
/// legacy `ReservaOrden` quedó retirado. CTA «Ver todas mis reservas»
/// → la pestaña «Reservas» (RF-10 web, misma ruta `/paciente/
/// reservas-vigentes` con su etiqueta nueva — D1). SOLO estilos de
/// `AppTheme`.
///
/// D10-portal (mismo espíritu que D10 de la pestaña): el VM de la tarjeta
/// llega INYECTADO y COMPARTIDO del shell (`crearRutasPaciente` lo arma
/// con el repo `reservas` y el paciente de la sesión — RN-08). La vista no
/// lo construye ni compone su fuente: `initState` solo llama `montar()`
/// (primera-carga-única) — volver al portal remonta la tarjeta con SUS
/// datos, badge y CTA intactos y CERO llamadas nuevas. La vista NO hace
/// `dispose` del VM: su vida es la del router, como `modeloReservas`.
class InicioPacienteView extends StatefulWidget {
  /// Clave del CTA «Ver todas mis reservas» (widget test M5).
  static const claveCta = Key('inicio-paciente-cta-reservas');

  const InicioPacienteView({
    super.key,
    required this.modelo,
    this.novedades,
    this.repositorioConsultas,
    this.pacienteId,
    this.repositorioPases,
  });

  /// Pases del paciente: de ellos sale el indicador «Pases vigentes» (los
  /// vigentes). `null` (tests/demos) → el indicador queda en «—».
  final PasesPacienteRepo? repositorioPases;

  static String get titulo => textosActuales.pacInicioTitulo;
  static String get subtitulo => textosActuales.pacInicioSubtitulo;

  /// Historia clínica del shell: de ella sale el total de consultas
  /// realizadas. `null` (tests/demos) → el indicador queda en «—».
  final ConsultasRepo? repositorioConsultas;

  /// Paciente de la sesión (RN-08); `null` → identidad demo.
  final String? pacienteId;

  /// VM COMPARTIDO del shell (D10-portal): única instancia de
  /// `InicioPacienteMovilViewModel` con vida del router; la vista SOLO lo
  /// monta (`montar()`) y lo escucha.
  final InicioPacienteMovilViewModel modelo;

  /// Modelo compartido de novedades. El inicio web ya no las muestra (tienen
  /// su sección «Novedades» en la barra); se conserva por compatibilidad.
  final NovedadesViewModel? novedades;

  @override
  State<InicioPacienteView> createState() => _InicioPacienteViewState();
}

class _InicioPacienteViewState extends State<InicioPacienteView> {
  late final InicioPacienteMovilViewModel _modelo = widget.modelo;

  @override
  void initState() {
    super.initState();
    // D10-portal: la entrada del montaje del VM compartido. Si el VM nunca
    // consultó dispara la carga (una consulta); si ya consultó una vez
    // (datos, vacío o ApiError asimilado) NO opera: la tarjeta quedó
    // servida en el shell (0 llamadas en el remontaje).
    _modelo.montar();
    _contarConsultas();
    _pases?.addListener(_alCambiarPases);
    _pases?.cargar();
  }

  /// Pases del paciente (indicador «Pases vigentes»); null sin repo.
  late final MisPasesViewModel? _pases = widget.repositorioPases == null
      ? null
      : MisPasesViewModel(widget.repositorioPases!);

  void _alCambiarPases() => setState(() {});

  @override
  void dispose() {
    _pases?.removeListener(_alCambiarPases);
    _pases?.dispose();
    super.dispose();
  }

  int? _consultasRealizadas;

  Future<void> _contarConsultas() async {
    final repositorio = widget.repositorioConsultas;
    if (repositorio == null) return;
    try {
      final consultas = await repositorio.obtenerConsultasPaciente(
        widget.pacienteId ?? pacienteDemoId,
      );
      if (mounted) setState(() => _consultasRealizadas = consultas.length);
    } catch (_) {
      // Sin total: el indicador queda con «—».
    }
  }

  Widget _consulta(BuildContext context) {
    return ListenableBuilder(
      listenable: _modelo,
      builder: (context, _) {
        final consulta = _modelo.proximaConsulta;
        return Tarjeta(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // El ícono y el título conservan el layout de siempre; el
                  // badge del estado entra a su lado derecha (mockup).
                  Icon(
                    Icons.event_outlined,
                    size: 40,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: AppTheme.espacioMd),
                  Expanded(
                    child: Text(
                      textosActuales.pacProximaConsulta,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  if (consulta != null)
                    InsigniaEstadoReserva(estado: consulta.reserva.estado),
                ],
              ),
              const SizedBox(height: AppTheme.espacioMd),
              // Máquina de 3 estados del cuerpo de la tarjeta (RF-10 web):
              // 1) `cargando` de la lectura del historial → indicador de
              //    carga inline (spinner chico + copy de contexto) en vez
              //    del falso «vacío» de arranque; sin estilo hardcodeado
              //    (solo `Theme`/`AppTheme`).
              // 2) carga terminada sin consulta (también cuando la lectura
              //    degrada por ApiError — D8) → vacío de siempre.
              // 3) hay consulta → filas de datos + badge (heading) + CTA.
              if (_modelo.cargando)
                Row(
                  children: [
                    SizedBox(
                      width: AppTheme.iconoTamanoLugar,
                      height: AppTheme.iconoTamanoLugar,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: AppTheme.espacioSm),
                    Flexible(
                      child: Text(
                        textosActuales.pacBuscandoProximaConsulta,
                        style: AppTheme.textoDetalleMeta.copyWith(
                          color: AppTheme.paleta(context).textoSecundario,
                        ),
                      ),
                    ),
                  ],
                )
              else if (consulta == null)
                // Vacío de SIEMPRE (también cuando la carga degrada por
                // ApiError — el portal no se bloquea).
                Text(textosActuales.pacSinProximasConsultas)
              else ...[
                Row(
                  children: [
                    AvatarPersona(
                      key: const Key('avatar-medico-proxima-consulta'),
                      url: consulta.urlFotoMedico,
                      nombre: consulta.medico,
                      radio: AppTheme.radioAvatarListaChico,
                    ),
                    const SizedBox(width: AppTheme.espacioSm),
                    Expanded(child: Text(textosActuales.pacMedicoDato(consulta.medico))),
                  ],
                ),
                Text(textosActuales.pacEspecialidadDato(consulta.especialidad)),
                Text(textosActuales.pacFechaDato(_fechaLargaConHora(consulta.reserva.fecha))),
                Text(textosActuales.pacConsultorioDato(consulta.consultorio)),
                Text(textosActuales.pacCodigo(consulta.codigo)),
                Center(
                  child: TextButton(
                    key: InicioPacienteView.claveCta,
                    onPressed: () =>
                        context.goNamed(RutaApp.pacienteReservasVigentes.name),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.paleta(context).primario,
                    ),
                    child: Text(
                      textosActuales.pacVerTodasReservas,
                      style: AppTheme.textoEnlacePrimarioMovil.copyWith(
                        color: AppTheme.paleta(context).primario,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  /// Fecha larga es-UY de `fechas_es` (no el `day/month/year` crudo) + hora
  /// cuando el transporte la trae («Miércoles 5 de noviembre de 2026,
  /// 09:30») — igual criterio de degradación a medianoche que
  /// `TarjetaReserva`.
  String _fechaLargaConHora(DateTime fecha) {
    final conHora = fecha.hour != 0 || fecha.minute != 0;
    return conHora
        ? diaYHora(fecha)
        : fechaConDia(fecha);
  }

  /// Pie del panel: aviso de pases por vencer y «Próxima consulta». Las
  /// novedades ya no van acá: tienen su sección en la barra superior.
  Widget _pie(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AvisoPasesPorVencer(
        pases: _pases?.pases,
        onVerPases: () => context.goNamed(RutaApp.pacientePases.name),
      ),
      if (pasesPorVencer(_pases?.pases, hoy: DateTime.now()).isNotEmpty)
        const SizedBox(height: AppTheme.espacioMd),
      _consulta(context),
    ],
  );

  /// Valor de un total de reservas: «—» mientras se cargan.
  String _total(Iterable<VistaReserva> Function() reservas) =>
      _modelo.cargando ? InicioPanel.sinValor : '${reservas().length}';

  @override
  Widget build(BuildContext context) {
    final pie = _pie(context);
    return ListenableBuilder(
      listenable: _modelo,
      builder: (context, _) {
        final todas = [..._modelo.reservasProximas, ..._modelo.reservasPasadas];
        return InicioPanel(
          titulo: InicioPacienteView.titulo,
          subtitulo: InicioPacienteView.subtitulo,
          indicadores: [
            IndicadorPanel(
              key: const Key('indicador-cant-pases'),
              onTap: () => context.goNamed(RutaApp.pacientePases.name),
              icono: Icons.verified_outlined,
              etiqueta: textosActuales.pacPasesVigentes,
              valor: InicioPanel.formatear(
                cantidadPasesVigentes(_pases?.pases),
              ),
              fondoIcono: AppTheme.paleta(context).acentoPublicoSuave,
              colorIcono: AppTheme.paleta(context).acentoPublicoOscuro,
            ),
            IndicadorPanel(
              icono: Icons.event_available_outlined,
              etiqueta: textosActuales.pacReservasProximas,
              valor: _total(() => _modelo.reservasProximas),
              fondoIcono: AppTheme.paleta(context).acentoPublicoSuave,
              colorIcono: AppTheme.paleta(context).acentoPublicoOscuro,
            ),
            IndicadorPanel(
              icono: Icons.receipt_long_outlined,
              etiqueta: textosActuales.pacOrdenesEmitidas,
              valor: _total(
                () => todas.where(
                  (vista) => vista.reserva.estado == EstadoReserva.EMITIDO,
                ),
              ),
              fondoIcono: AppTheme.paleta(context).fondoControl,
              colorIcono: AppTheme.paleta(context).primario,
            ),
            IndicadorPanel(
              icono: Icons.assignment_outlined,
              etiqueta: textosActuales.pacConsultasRealizadas,
              valor: InicioPanel.formatear(_consultasRealizadas),
              fondoIcono: AppTheme.paleta(context).fondoControl,
              colorIcono: AppTheme.paleta(context).primario,
            ),
          ],
          modulos: [
            for (final (seccion, color) in _modulos)
              TarjetaModuloPanel(
                key: ValueKey('acceso-paciente-${seccion.name}'),
                titulo: seccion.texto,
                descripcion: seccion.descripcion,
                icono: seccion.icono,
                color: color,
                onAcceder: () => context.goNamed(seccion.ruta.name),
              ),
          ],
          pie: pie,
        );
      },
    );
  }
}

/// Módulos del inicio con su color.
const _modulos = <(SeccionPaciente, Color)>[
  (SeccionPaciente.reservarOrden, AppTheme.azulModuloAdmin),
  (SeccionPaciente.historiaClinica, AppTheme.verdeAzuladoModuloAdmin),
  (SeccionPaciente.reservasVigentes, AppTheme.azulMarinoModuloAdmin),
  (SeccionPaciente.pases, AppTheme.verdeAzuladoModuloAdmin),
];
