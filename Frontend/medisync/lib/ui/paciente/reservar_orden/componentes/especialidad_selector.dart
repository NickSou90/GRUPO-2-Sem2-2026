// Selector de especialidad de «Reservar Orden V2» (CU 2.2) — componente
// fino del plan §4.1: envuelve al `CampoSelector` compartido con el
// vocabulario del mock-up (label «Especialidad», placeholder «Seleccionar
// especialidad»). Se deshabilita mientras la cascada calcula la agenda.
import 'package:flutter/material.dart';

import '../../../../data/repositories/datos_demo_reserva.dart';
import '../../../componentes/campo_selector.dart';

class SelectorEspecialidad extends StatelessWidget {
  const SelectorEspecialidad({
    super.key,
    required this.especialidades,
    this.seleccionada,
    required this.onSeleccionar,
    this.bloqueado = false,
    this.claveCampo,
  });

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
      etiqueta: 'Especialidad',
      textoVacio: 'Seleccionar especialidad',
      valor: seleccionada,
      onChanged: bloqueado ? null : onSeleccionar,
      items: [
        for (final especialidad in especialidades)
          OpcionSelector(especialidad.id, especialidad.nombre),
      ],
    );
  }
}
