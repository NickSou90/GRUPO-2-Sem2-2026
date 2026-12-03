import 'package:flutter/material.dart';

import '../../../../domain/models/turno.dart';
import '../../../componentes/avatar_usuario.dart';
import '../../../componentes/tarjeta.dart';
import '../../../estilos/app_theme.dart';
import 'badge_estado_turno.dart';
import '../../../../l10n/idioma_app.dart';

/// Tarjeta del listado «Turnos de atención» (`.surface-card` del mock-up):
/// título H3 «{médico} — {especialidad}», [BadgeEstadoTurno], línea de
/// detalles «{día} · {franja} · {consultorio} · {capacidadMaxima} números»
/// y la acción según el estado del turno.
///
/// Los textos resueltos (médico, especialidad y consultorio por ID) los pasa
/// la vista desde el view model; el widget es solo presentacional.
///
/// La acción «Habilitar» NO existe en el mock-up (los suspendidos son solo
/// informativos ahí): la exige el brief (divergencia §7.5 del plan).
class TarjetaTurno extends StatelessWidget {
  const TarjetaTurno({
    super.key,
    required this.turno,
    required this.nombreMedico,
    required this.textoEspecialidad,
    required this.textoConsultorio,
    this.urlFotoMedico,
    this.onSuspender,
    this.onHabilitar,
  });

  final Turno turno;

  /// Nombre completo del médico del turno (resuelto por ID).
  final String nombreMedico;

  /// Texto de la especialidad del turno ('' si el turno no la trae).
  final String textoEspecialidad;

  /// Texto del consultorio del turno (resuelto por ID).
  final String textoConsultorio;

  /// Foto de perfil del médico; `null` muestra sus iniciales.
  final String? urlFotoMedico;

  /// Abre el diálogo de suspensión (acción de los turnos `HABILITADO`).
  final ValueChanged<Turno>? onSuspender;

  /// Abre el diálogo de habilitación (acción de los `SUSPENDIDO_*`).
  final ValueChanged<Turno>? onHabilitar;

  @override
  Widget build(BuildContext context) {
    final temas = Theme.of(context).textTheme;
    final titulo = textoEspecialidad.isEmpty
        ? nombreMedico
        : '$nombreMedico — $textoEspecialidad';

    return Tarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AvatarPersona(
                key: ValueKey('avatar-medico-turno-${turno.id}'),
                url: urlFotoMedico,
                nombre: nombreMedico,
                radio: AppTheme.radioAvatarLista,
              ),
              const SizedBox(width: AppTheme.espacioMd),
              Expanded(child: Text(titulo, style: temas.titleLarge)),
              const SizedBox(width: AppTheme.espacioMd),
              BadgeEstadoTurno(estado: turno.estado),
            ],
          ),
          const SizedBox(height: AppTheme.espacioSm),
          Text(
            '${turno.diaSemana.etiqueta} · ${turno.franja} · $textoConsultorio · '
            '${textosActuales.funNumerosCantidad(turno.capacidadMaxima)}',
            style: temas.bodyMedium,
          ),
          const SizedBox(height: AppTheme.espacioMd),
          if (turno.estado == EstadoTurno.HABILITADO)
            OutlinedButton(
              onPressed: onSuspender == null ? null : () => onSuspender!(turno),
              child: Text(textosActuales.funSuspenderTurno),
            )
          else
            OutlinedButton(
              onPressed: onHabilitar == null ? null : () => onHabilitar!(turno),
              child: Text(textosActuales.funHabilitar),
            ),
        ],
      ),
    );
  }
}
