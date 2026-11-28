import 'package:flutter/material.dart';

import '../../../../estilos/app_theme.dart';
import '../../../componentes/aviso_pase_reserva.dart';
import '../textos_reserva_orden.dart';

/// Paso 1 del wizard (dropdown readonly del mockup). Etiqueta «Especialidad»
/// con el campo readonly de `--msmov-touch-min` (48px, altura ≥ varios
/// targets) que al tocar abre el menú con las especialidades con turnos.
/// Cuando hay valor elegido, el campo lo muestra en vez del placeholder.
class SelectorEspecialidadMovil extends StatelessWidget {
  const SelectorEspecialidadMovil({
    super.key,
    required this.opciones,
    this.valor,
    required this.seleccionar,
    this.conPase = const {},
    this.conPaseVigente = const {},
  });

  /// Especialidades derivadas de los turnos demo (VM).
  final List<String> opciones;

  /// Opciones que exigen pase previo (RN-02): el menú las marca.
  final Set<String> conPase;

  /// De [conPase], las que el paciente puede reservar hoy con un pase
  /// vigente: el menú las resalta en verde.
  final Set<String> conPaseVigente;

  /// Valor elegido; null muestra el placeholder del mockup.
  final String? valor;

  final ValueChanged<String> seleccionar;

  @override
  Widget build(BuildContext context) {
    // El menú desplegado comparte el ancho del campo: `LayoutBuilder` mide el
    // mismo disponible que estira al `Container` del campo (el selector vive
    // en columnas `CrossAxisAlignment.stretch`) y lo fija como min=max del
    // `constraints` del `PopupMenuButton` (antes era un máximo fijo de 360).
    return LayoutBuilder(
      builder: (context, limites) {
        final anchoCampo = limites.maxWidth.isFinite ? limites.maxWidth : 360.0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              TextosReservaOrden.etiquetaEspecialidad,
              style: AppTheme.etiquetaCampo,
            ),
            const SizedBox(height: AppTheme.espacioSm),
            PopupMenuButton<String>(
              tooltip: TextosReservaOrden.tooltipSelectorEspecialidad,
              position: PopupMenuPosition.under,
              constraints: BoxConstraints(
                minWidth: anchoCampo,
                maxWidth: anchoCampo,
              ),
              onSelected: seleccionar,
              itemBuilder: (context) => [
                // Primero las que se pueden reservar hoy; las bloqueadas
                // al final.
                for (final opcion in ordenarPorPase(
                  opciones,
                  requierePase: conPase.contains,
                  tienePase: conPaseVigente.contains,
                ))
                  PopupMenuItem<String>(
                    value: opcion,
                    height: AppTheme.altoTapMinimo,
                    child: EtiquetaEspecialidadReserva(
                      nombre: opcion,
                      requierePase: conPase.contains(opcion),
                      tienePase: conPaseVigente.contains(opcion),
                      estilo: AppTheme.textoAccionMovil,
                    ),
                  ),
              ],
              child: Container(
                key: const ValueKey('selector-especialidad'),
                constraints: const BoxConstraints(
                  minHeight: AppTheme.altoTapMinimo,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.espacioMd,
                  vertical: AppTheme.espacioSm + 4,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.paleta(context).superficie,
                  borderRadius: BorderRadius.circular(AppTheme.radioCampo),
                  border: Border.all(color: AppTheme.paleta(context).borde),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        valor ?? TextosReservaOrden.hintSelectorEspecialidad,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: valor == null
                            ? AppTheme.subtituloCabeceraMovil
                            : AppTheme.textoValorInformacion,
                      ),
                    ),
                    const SizedBox(width: AppTheme.espacioXs),
                     Icon(
                      Icons.expand_more,
                      size: 20,
                      color: AppTheme.paleta(context).textoSecundario,
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
