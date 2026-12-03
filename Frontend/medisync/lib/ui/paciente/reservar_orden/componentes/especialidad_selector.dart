// Selector de especialidad de «Reservar Orden V2» (CU 2.2) — componente
// fino del plan §4.1: envuelve al `CampoSelector` compartido con el
// vocabulario del mock-up (label «Especialidad», placeholder «Seleccionar
// especialidad»). Se deshabilita mientras la cascada calcula la agenda.
import 'package:flutter/material.dart';

import '../../../../domain/models/catalogo_reserva.dart';
import '../../../../domain/models/pase_paciente.dart';
import '../../../componentes/campo_selector.dart';
import '../../componentes/aviso_pase_reserva.dart';
import '../../../../l10n/idioma_app.dart';

class SelectorEspecialidad extends StatelessWidget {
  const SelectorEspecialidad({
    super.key,
    required this.especialidades,
    this.seleccionada,
    required this.onSeleccionar,
    this.bloqueado = false,
    this.claveCampo,
    this.pases,
  });

  /// Pases del paciente: las que exigen pase y tienen uno vigente se
  /// resaltan. null (sin datos) → solo la marca «requiere pase».
  final List<PasePaciente>? pases;

  /// Solo las opciones con turnos habilitados las arma el ViewModel
  /// (`especialidadesConTurnos`); acá no se filtra nada.
  final List<ReferenciaEspecialidad> especialidades;
  final int? seleccionada;
  final ValueChanged<int?> onSeleccionar;
  final bool bloqueado;
  final Key? claveCampo;

  @override
  Widget build(BuildContext context) {
    return CampoSelector<int>(
      claveCampo: claveCampo,
      etiqueta: textosActuales.comunEspecialidad,
      textoVacio: textosActuales.pacSeleccionarEspecialidad,
      valor: seleccionada,
      onChanged: bloqueado ? null : onSeleccionar,
      items: [
        // Primero las que se pueden reservar hoy; las bloqueadas al final.
        for (final especialidad in ordenarPorPase(
          especialidades,
          requierePase: (e) => e.requierePase,
          tienePase: (e) => tienePaseVigentePara(pases, e.id),
        ))
          OpcionSelector(
            especialidad.id,
            especialidad.nombre,
            // RN-02: el paciente ve de entrada cuáles exigen pase y si ya
            // tiene uno que le sirva.
            contenido: EtiquetaEspecialidadReserva(
              nombre: especialidad.nombre,
              requierePase: especialidad.requierePase,
              tienePase:
                  especialidad.requierePase &&
                  tienePaseVigentePara(pases, especialidad.id),
            ),
          ),
      ],
    );
  }
}
