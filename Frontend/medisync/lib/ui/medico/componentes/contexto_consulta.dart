import 'package:flutter/material.dart';

import '../../../domain/models/agenda.dart';
import '../../componentes/avatar_usuario.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import '../../../l10n/idioma_app.dart';

/// Encabezado de la consulta: paciente, número, cédula, fecha y especialidad
/// en una franja a lo ancho (se acomoda en varias líneas si no entra). Con
/// [onVolver] lleva al principio el botón para volver a «Crear consulta».
class ContextoConsulta extends StatelessWidget {
  const ContextoConsulta({
    super.key,
    required this.reserva,
    this.onVolver,
    this.mostrarVolver = false,
  });

  final ReservaOrden reserva;

  /// Vuelve a «Crear consulta»; null con [mostrarVolver] → botón deshabilitado
  /// (p. ej. mientras se guarda).
  final VoidCallback? onVolver;
  final bool mostrarVolver;

  @override
  Widget build(BuildContext context) {
    final fecha =
        '${reserva.fecha.day}/${reserva.fecha.month}/${reserva.fecha.year}'
        '${reserva.hora == null ? '' : ' · ${reserva.hora}'}';
    final datos = Wrap(
      alignment: WrapAlignment.center,
      spacing: AppTheme.espacioLg,
      runSpacing: AppTheme.espacioSm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        // Paciente: nombre y, debajo, la cédula.
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppTheme.espacioSm,
          children: [
            if (reserva.paciente != null)
              AvatarPersona(
                key: const Key('avatar-paciente-consulta'),
                url: reserva.urlFotoPaciente,
                nombre: reserva.paciente!,
                radio: AppTheme.radioAvatarLista,
              ),
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (reserva.paciente != null)
                    Text(reserva.paciente!, style: AppTheme.etiquetaCampo),
                  if (reserva.cedulaPaciente != null)
                    Text(
                      textosActuales.medCedulaDato(reserva.cedulaPaciente!),
                      style: AppTheme.textoAyudaCampo,
                    ),
                ],
              ),
            ),
          ],
        ),
        // Consulta: número y, debajo, fecha y hora.
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppTheme.espacioSm,
          children: [
             Icon(Icons.event_outlined, color: AppTheme.paleta(context).primario),
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    textosActuales.medConsultaNumero(reserva.numero),
                    style: AppTheme.etiquetaCampo,
                  ),
                  Text(fecha, style: AppTheme.textoAyudaCampo),
                ],
              ),
            ),
          ],
        ),
        if (reserva.especialidad != null)
          _Dato(Icons.medical_services_outlined, reserva.especialidad!),
      ],
    );
    final volver = TextButton.icon(
      onPressed: onVolver,
      icon: const Icon(Icons.arrow_back),
      label: Text(textosActuales.medVolverCrearConsulta),
    );
    return Tarjeta(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.espacioMd,
        vertical: AppTheme.espacioSm,
      ),
      child: !mostrarVolver
          ? Center(child: datos)
          : LayoutBuilder(
              // «Volver» a la izquierda y los datos centrados respecto de toda
              // la franja: a cada lado de los datos se reserva el ancho del
              // botón, así quedan en el centro y nunca se superponen. Si no
              // entran, «Volver» va arriba.
              builder: (context, espacio) =>
                  espacio.maxWidth < AppTheme.anchoEncabezadoConsultaEnLinea
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppTheme.espacioXs,
                      children: [
                        Align(alignment: Alignment.centerLeft, child: volver),
                        Center(child: datos),
                      ],
                    )
                  : Stack(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal:
                                AppTheme.anchoBotonVolverConsulta +
                                AppTheme.espacioMd,
                          ),
                          child: Center(child: datos),
                        ),
                        Positioned(
                          left: 0,
                          top: 0,
                          bottom: 0,
                          width: AppTheme.anchoBotonVolverConsulta,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: volver,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato(this.icono, this.texto);

  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: AppTheme.espacioXs,
    children: [
      Icon(icono, color: AppTheme.paleta(context).primario),
      Flexible(child: Text(texto, style: AppTheme.textoAyudaCampo)),
    ],
  );
}
