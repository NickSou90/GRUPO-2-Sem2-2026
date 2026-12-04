// Tarjeta del grid de médicos del mock-up V2 «Reservar Orden» (componente
// `tarjeta-medico`): tarjeta-botón seleccionable con nombre, línea
// «Próximo disponible: …», íconos de meta (consultorios y horarios libres)
// y estados del mock: borde primario + fondo suave + check al elegirla.
import 'package:flutter/material.dart';

import '../../../componentes/avatar_usuario.dart';
import '../../../estilos/app_theme.dart';
import '../../../../l10n/idioma_app.dart';

class TarjetaMedico extends StatelessWidget {
  const TarjetaMedico({
    super.key,
    required this.nombre,
    required this.proximoTexto,
    required this.consultoriosTexto,
    required this.totalHorariosTexto,
    required this.seleccionada,
    this.onSeleccionar,
    this.urlFoto,
  });

  /// Foto de perfil del médico; `null` muestra sus iniciales.
  final String? urlFoto;

  /// «Dr. Orlando Fernández» (o «Médico `#<id>`» sin nombre resuelto).
  final String nombre;

  /// «Miércoles 28 de octubre · 09:00 h» cuando hay agenda (formato del
  /// viewModel `textoProximo`); null → «Sin disponibilidad en las próximas
  /// cuatro semanas» en lugar del destacado en éxito.
  final String? proximoTexto;
  final String consultoriosTexto;
  final String totalHorariosTexto;
  final bool seleccionada; // borde primario + fondo suave + check del mock
  final VoidCallback? onSeleccionar;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: seleccionada ? AppTheme.paleta(context).primarioSuave : AppTheme.paleta(context).superficie,
      borderRadius: BorderRadius.circular(AppTheme.radio),
      child: InkWell(
        onTap: onSeleccionar,
        borderRadius: BorderRadius.circular(AppTheme.radio),
        child: Container(
          padding: const EdgeInsets.all(AppTheme.espacioMd),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.radio),
            border: Border.all(
              color: seleccionada ? AppTheme.paleta(context).primario : AppTheme.paleta(context).borde,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AvatarPersona(
                url: urlFoto,
                nombre: nombre,
                radio: AppTheme.radioAvatarLista,
              ),
              const SizedBox(width: AppTheme.espacioMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      nombre,
                      style: AppTheme.textoBoton.copyWith(
                        color: AppTheme.paleta(context).texto,
                        fontSize: 15,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppTheme.espacioXs),
                    Text(
                      proximoTexto == null
                          ? textosActuales.pacSinDisponibilidad
                          : textosActuales.pacProximoDisponible(proximoTexto!),
                      style: proximoTexto == null
                          ? AppTheme.etiquetaOpcional
                          : AppTheme.estiloConPaleta(
                              context,
                              AppTheme.textoDetalleProximo,
                            ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppTheme.espacioSm),
                    FilaMeta(
                      icono: Icons.local_hospital_outlined,
                      texto: consultoriosTexto,
                    ),
                    const SizedBox(height: AppTheme.espacioXs),
                    FilaMeta(
                      icono: Icons.schedule_outlined,
                      texto: totalHorariosTexto,
                    ),
                  ],
                ),
              ),
              if (seleccionada) ...[
                const SizedBox(width: AppTheme.espacioSm),
                // Check del mock sobre la tarjeta elegida (plan §9: exito).
                Icon(
                  Icons.check_circle,
                  size: 20,
                  color: AppTheme.colorConPaleta(context, AppTheme.exito),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Fila ícono + texto del bloque meta del mock-up (sin emojis: íconos de
/// Material sobre el mismo tono de texto secundario).
class FilaMeta extends StatelessWidget {
  const FilaMeta({super.key, required this.icono, required this.texto});

  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icono, size: 14, color: AppTheme.paleta(context).textoSecundario),
        const SizedBox(width: AppTheme.espacioXs),
        Flexible(
          child: Text(
            texto,
            style: AppTheme.textoDetalleMeta,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
