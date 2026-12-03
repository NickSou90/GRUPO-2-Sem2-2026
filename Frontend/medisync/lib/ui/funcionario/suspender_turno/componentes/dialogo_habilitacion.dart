import 'package:flutter/material.dart';

import '../../../../domain/models/turno.dart';
import '../../../componentes/banner_mensaje.dart';
import '../../../componentes/boton_principal.dart';
import '../../../componentes/tarjeta.dart';
import '../../../estilos/app_theme.dart';
import '../suspender_turno_view_model.dart';
import '../../../../l10n/idioma_app.dart';

/// Diálogo de habilitación de un turno suspendido: día y franja horaria
/// editables precargados del turno (dropdown + `showTimePicker`) →
/// «Confirmar».
///
/// Este diálogo NO existe en el mock-up (allí los suspendidos son solo
/// informativos): lo exige el brief y sus textos los fija el plan
/// (divergencia §7.5). Un 409 (RN-03, franja en conflicto) se muestra con
/// `mensajeDeBackend` DENTRO del diálogo, sin cerrarlo y sin perder los
/// valores editados; 404 → el diálogo se cierra y el view model recarga el
/// listado; éxito → el diálogo se cierra y el banner global de éxito lo
/// pone el view model.
class DialogoHabilitacion extends StatefulWidget {
  const DialogoHabilitacion({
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
          child: DialogoHabilitacion(turno: turno, viewModel: viewModel),
        ),
      ),
    );
  }

  @override
  State<DialogoHabilitacion> createState() => _DialogoHabilitacionState();
}

class _DialogoHabilitacionState extends State<DialogoHabilitacion> {
  // Valores editables locales: un 409 NO cierra el diálogo, así que se
  // conservan tal como los dejó el funcionario.
  late DiaSemana _dia = widget.turno.diaSemana;
  late TimeOfDay _horaInicio = _parsearHora(widget.turno.horaInicioCorta);
  late TimeOfDay _horaFin = _parsearHora(widget.turno.horaFinCorta);

  /// '09:00' o '09:00:00' → `TimeOfDay`.
  static TimeOfDay _parsearHora(String hora) {
    final partes = hora.split(':');
    return TimeOfDay(hour: int.parse(partes[0]), minute: int.parse(partes[1]));
  }

  /// `TimeOfDay` → '09:00' (presentación, igual que `horaInicioCorta`).
  static String _formatearHora(TimeOfDay hora) {
    final hh = hora.hour.toString().padLeft(2, '0');
    final mm = hora.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  Future<void> _elegirHoraInicio() async {
    final elegida = await showTimePicker(
      context: context,
      initialTime: _horaInicio,
    );
    if (elegida != null) {
      setState(() => _horaInicio = elegida);
    }
  }

  Future<void> _elegirHoraFin() async {
    final elegida = await showTimePicker(
      context: context,
      initialTime: _horaFin,
    );
    if (elegida != null) {
      setState(() => _horaFin = elegida);
    }
  }

  /// Envía el día y la franja editados como 'HH:mm:ss' (p. ej. '09:00:00';
  /// el contrato `ModificacionTurnoRequest` usa `LocalTime` completo).
  /// Éxito → cierra el diálogo (el banner de éxito lo puso el view model);
  /// 404 → también cierra; 409 y otros → banner interno sin cerrar.
  Future<void> _confirmar() async {
    final resultado = await widget.viewModel.habilitar(
      turnoId: widget.turno.id,
      diaSemana: _dia,
      horaInicio: '${_formatearHora(_horaInicio)}:00',
      horaFin: '${_formatearHora(_horaFin)}:00',
    );
    if (!mounted || resultado == ResultadoAccion.error) {
      return;
    }
    Navigator.of(context).pop();
  }

  void _cancelar() => Navigator.of(context).pop();

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    final temas = Theme.of(context).textTheme;

    return Tarjeta(
      child: ListenableBuilder(
        listenable: viewModel,
        builder: (context, _) {
          final bloqueado = viewModel.habilitandoTurno;

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(textosActuales.funHabilitarTurno, style: temas.titleLarge),
                  ),
                  IconButton(
                    tooltip: textosActuales.comunCerrar,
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
              DropdownButtonFormField<DiaSemana>(
                initialValue: _dia,
                decoration: InputDecoration(
                  labelText: textosActuales.funDiaSemana,
                ),
                items: [
                  for (final dia in DiaSemana.values)
                    DropdownMenuItem(value: dia, child: Text(dia.etiqueta)),
                ],
                onChanged: bloqueado
                    ? null
                    : (dia) {
                        if (dia != null) {
                          setState(() => _dia = dia);
                        }
                      },
              ),
              const SizedBox(height: AppTheme.espacioMd),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppTheme.radioCampo),
                      onTap: bloqueado ? null : _elegirHoraInicio,
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: textosActuales.funHoraInicio,
                        ),
                        child: Text(_formatearHora(_horaInicio)),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTheme.espacioMd),
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppTheme.radioCampo),
                      onTap: bloqueado ? null : _elegirHoraFin,
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: textosActuales.funHoraFin,
                        ),
                        child: Text(_formatearHora(_horaFin)),
                      ),
                    ),
                  ),
                ],
              ),
              if (viewModel.errorHabilitacion != null) ...[
                const SizedBox(height: AppTheme.espacioMd),
                BannerMensaje(
                  tipo: TipoBanner.error,
                  texto: viewModel.errorHabilitacion!,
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
                    child: Text(textosActuales.comunCancelar),
                  ),
                  BotonPrincipal(
                    texto: textosActuales.comunConfirmar,
                    cargando: viewModel.habilitandoTurno,
                    onPressed: viewModel.habilitandoTurno ? null : _confirmar,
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
