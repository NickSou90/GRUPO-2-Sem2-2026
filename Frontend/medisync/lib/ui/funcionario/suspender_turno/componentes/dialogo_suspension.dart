import 'package:flutter/material.dart';

import '../../../../domain/models/turno.dart';
import '../../../componentes/avatar_usuario.dart';
import '../../../componentes/banner_mensaje.dart';
import '../../../componentes/mostrar_al_aparecer.dart';
import '../../../componentes/boton_principal.dart';
import '../../../componentes/tarjeta.dart';
import '../../../estilos/app_theme.dart';
import '../suspender_turno_view_model.dart';

/// Diálogo de suspensión en dos pasos del CU 4.2 (`.suspension-dialogo` del
/// mock-up, ancho ~680): radios «Temporal»/«Permanente» → «Revisar
/// suspensión» (preview con fecha de entrada en vigor y reservas afectadas)
/// → «Confirmar suspensión» enviando la fecha EXACTA del preview.
///
/// El «Suspender hasta (inclusive)» del mock NO se implementa: el contrato
/// backend no tiene fecha de fin (divergencia §7.1 del plan). Tampoco la
/// columna fecha/hora de las reservas (§7.2: el `ReservaDeTurnoDTO` no la
/// viaja) — cada fila muestra «{numeroEnTurno} · {nombrePaciente} ·
/// {cedulaPaciente} · {estado.etiqueta}».
class DialogoSuspension extends StatefulWidget {
  const DialogoSuspension({
    super.key,
    required this.turno,
    required this.viewModel,
  });

  final Turno turno;
  final SuspenderTurnoViewModel viewModel;

  /// Abre el diálogo sobre [turno] (la vista ya hizo `seleccionarTurno`).
  static Future<void> mostrar(
    BuildContext context,
    Turno turno,
    SuspenderTurnoViewModel viewModel,
  ) {
    return showDialog<void>(
      context: context,
      builder: (contexto) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(AppTheme.espacioMd),
        constraints: const BoxConstraints(maxWidth: 680),
        child: SingleChildScrollView(
          child: DialogoSuspension(turno: turno, viewModel: viewModel),
        ),
      ),
    );
  }

  @override
  State<DialogoSuspension> createState() => _DialogoSuspensionState();
}

class _DialogoSuspensionState extends State<DialogoSuspension> {
  /// Pasos 4–5: pide el preview al view model (que maneja los `ApiError` en
  /// estado); solo cierra el diálogo si fue un 404 (`ResultadoAccion.cerrar`).
  Future<void> _revisar() async {
    final resultado = await widget.viewModel.previsualizar(
      turnoId: widget.turno.id,
      tipo: widget.viewModel.tipoElegido,
    );
    if (!mounted || resultado != ResultadoAccion.cerrar) {
      return;
    }
    Navigator.of(context).pop();
  }

  /// Pasos 6–7: confirma con la fecha EXACTA del preview (nunca recalculada).
  /// Éxito → cierra el diálogo (el banner de éxito global lo puso el view
  /// model); 404 → también cierra; otros errores → banner interno sin cerrar.
  Future<void> _confirmar() async {
    final preview = widget.viewModel.preview;
    if (preview == null) {
      return;
    }
    final resultado = await widget.viewModel.confirmar(
      turnoId: widget.turno.id,
      tipo: preview.tipo,
      fechaEntradaEnVigor: preview.fechaEntradaEnVigor,
      // La huella del preview es parte del contrato (`SuspenderTurnoRequest`):
      // el demo y el backend real siempre la marcan; si algún productor la
      // omitiera el `!` lo volaría rápido en test, no en producción.
      huellaReservasConfirmadas: preview.huellaReservasConfirmadas!,
    );
    if (!mounted || resultado == ResultadoAccion.error) {
      return;
    }
    Navigator.of(context).pop();
  }

  /// Paso 6.1A: cancela SIN llamar a la API (cierra y descarta, sin efectos).
  void _cancelar() => Navigator.of(context).pop();

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    final temas = Theme.of(context).textTheme;

    return Tarjeta(
      child: ListenableBuilder(
        listenable: viewModel,
        builder: (context, _) {
          final bloqueado =
              viewModel.previsualizando || viewModel.confirmandoSuspension;
          final preview = viewModel.preview;

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Suspender turno', style: temas.titleLarge),
                  ),
                  IconButton(
                    tooltip: 'Cerrar',
                    onPressed: bloqueado ? null : _cancelar,
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.espacioSm),
              Text(
                '${viewModel.nombreMedicoDe(widget.turno)} · '
                '${viewModel.textoEspecialidadDe(widget.turno)} · '
                '${widget.turno.diaSemana.etiqueta}, ${widget.turno.franja} · '
                '${viewModel.textoConsultorioDe(widget.turno)}',
                style: temas.bodyMedium,
              ),
              const SizedBox(height: AppTheme.espacioLg),
              Text(
                'Tipo de suspensión',
                style: temas.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              RadioGroup<TipoSuspension>(
                groupValue: viewModel.tipoElegido,
                onChanged: (valor) {
                  if (valor != null) {
                    viewModel.elegirTipoSuspension(valor);
                  }
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RadioListTile<TipoSuspension>(
                      title: const Text('Temporal'),
                      value: TipoSuspension.TEMPORAL,
                      enabled: bloqueado ? false : null,
                    ),
                    RadioListTile<TipoSuspension>(
                      title: const Text('Permanente'),
                      value: TipoSuspension.PERMANENTE,
                      enabled: bloqueado ? false : null,
                    ),
                  ],
                ),
              ),
              if (viewModel.errorSuspension != null) ...[
                const SizedBox(height: AppTheme.espacioMd),
                BannerMensaje(
                  tipo: TipoBanner.error,
                  texto: viewModel.errorSuspension!,
                ),
              ],
              if (preview != null) ...[
                const SizedBox(height: AppTheme.espacioLg),
                // Aparece al elegir el tipo: se lleva a la vista.
                MostrarAlAparecer(
                  clave: preview,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Revisar suspensión', style: temas.titleLarge),
                      const SizedBox(height: AppTheme.espacioSm),
                      Text(
                        'Entrará en vigor el '
                        '${formatearFechaTurno(preview.fechaEntradaEnVigor)}.',
                        style: temas.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppTheme.espacioSm),
                      Text(
                        preview.reservasAfectadas.isEmpty
                            ? 'No hay reservas confirmadas pendientes. La suspensión '
                                  'se aplica de forma inmediata.'
                            : 'Se mantienen ${preview.reservasAfectadas.length} '
                                  'reservas confirmadas. La suspensión comienza '
                                  'después de la última consulta reservada.',
                        style: temas.bodyMedium,
                      ),
                      if (preview.reservasAfectadas.isNotEmpty) ...[
                        const SizedBox(height: AppTheme.espacioSm),
                        for (final reserva in preview.reservasAfectadas)
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppTheme.espacioXs,
                            ),
                            child: Row(
                              children: [
                                AvatarPersona(
                                  key: ValueKey(
                                    'avatar-paciente-afectado-${reserva.reservaId}',
                                  ),
                                  url: reserva.urlFotoPaciente,
                                  nombre: reserva.nombrePaciente,
                                  radio: AppTheme.radioAvatarListaChico,
                                ),
                                const SizedBox(width: AppTheme.espacioSm),
                                Expanded(
                                  child: Text(
                                    '${reserva.numeroEnTurno} · ${reserva.nombrePaciente} · '
                                    '${reserva.cedulaPaciente} · ${reserva.estado.etiqueta}',
                                    style: temas.bodyMedium,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppTheme.espacioLg),
              const Divider(),
              const SizedBox(height: AppTheme.espacioSm),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: AppTheme.espacioMd,
                runSpacing: AppTheme.espacioSm,
                children: [
                  OutlinedButton(
                    onPressed: bloqueado ? null : _cancelar,
                    child: const Text('Cancelar'),
                  ),
                  if (preview == null)
                    BotonPrincipal(
                      texto: 'Revisar suspensión',
                      cargando: viewModel.previsualizando,
                      onPressed: viewModel.previsualizando ? null : _revisar,
                    )
                  else
                    BotonPrincipal(
                      texto: 'Confirmar suspensión',
                      cargando: viewModel.confirmandoSuspension,
                      onPressed: viewModel.confirmandoSuspension
                          ? null
                          : _confirmar,
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
