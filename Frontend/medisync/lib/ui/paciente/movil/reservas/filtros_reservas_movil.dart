// Barra de filtros de la pestaña «Reservas» del cliente móvil (RF-10/11):
// la usan las DOS solapas («Próximas» y «Pasadas») del `PanelReservas`.
//
// Widget puro: no conoce al VM. El panel le pasa los filtros vigentes de la
// solapa y los callbacks de esa solapa (en «Pasadas» van al repo; en
// «Próximas» se aplican en el cliente). Tokens SOLO de `AppTheme` (regla 2
// de AGENTS.md).

import 'package:flutter/material.dart';

import '../../../../domain/models/catalogo_reserva.dart';
import '../../../../domain/models/filtro_historial.dart';
import '../../../componentes/campo_selector.dart';
import '../../../estilos/app_theme.dart';
import '../../componentes/selector_orden_reservas.dart';
import '../reservar_orden/componentes/fechas_es.dart';
import '../../../../l10n/idioma_app.dart';

/// Barra de filtros de una solapa de reservas: dropdown de especialidad
/// («Todas» + [opcionesEspecialidad]; sin catálogo se deshabilita), rango de
/// fechas con `showDateRangePicker` (mapea 1:1 a `desde/hasta` inclusivos),
/// orden con [SelectorOrdenReservas] («Creadas recientemente» / «Por
/// fecha» + dirección asc/desc) y «Limpiar filtros» (habilitado con
/// [hayFiltrosActivos]).
///
/// Ergonomía: targets ≥48px; orden y «Limpiar» en filas propias (AGENTS
/// regla 5: cero overflow a 320px).
class FiltrosReservasMovil extends StatelessWidget {
  const FiltrosReservasMovil({
    super.key,
    required this.filtros,
    required this.criterio,
    required this.direccion,
    required this.opcionesEspecialidad,
    required this.hayFiltrosActivos,
    required this.onAplicar,
    required this.onCriterio,
    required this.onLimpiar,
    this.primeraFecha,
    this.ultimaFecha,
  });

  /// Filtros vigentes de la solapa (null = sin filtros).
  final FiltroHistorialReservas? filtros;

  /// Criterio de orden vigente de la solapa.
  final CriterioOrdenReservas criterio;

  /// Dirección vigente de la solapa (la que muestra el botón de orden).
  final OrdenHistorial direccion;

  /// Opciones del dropdown (catálogo por contexto; vacío ⇒ deshabilitado).
  final List<ReferenciaEspecialidad> opcionesEspecialidad;

  /// Habilita «Limpiar filtros».
  final bool hayFiltrosActivos;

  /// Aplica un filtro compuesto (especialidad, rango y dirección).
  final Future<void> Function(FiltroHistorialReservas filtros) onAplicar;

  /// Cambia el criterio de orden.
  final ValueChanged<CriterioOrdenReservas> onCriterio;

  /// «Limpiar filtros».
  final Future<void> Function() onLimpiar;

  /// Límites del date range picker (default: 2000 – 2100). «Próximas» pasa
  /// hoy como primera fecha para no ofrecer rangos imposibles.
  final DateTime? primeraFecha;
  final DateTime? ultimaFecha;

  // — Claves de verificación (widget tests) —
  /// Contenedor raíz de la barra.
  static const claveBarra = Key('filtros-reservas-movil-barra');

  /// Dropdown de especialidad («Todas» + catálogo por contexto).
  static const claveEspecialidad = Key('filtros-reservas-movil-especialidad');

  /// Botón que abre `showDateRangePicker` (rango desde/hasta).
  static const claveRangoFechas = Key('filtros-reservas-movil-rango-fechas');

  /// Botón «Limpiar filtros» de la barra.
  static const claveLimpiar = Key('filtros-reservas-movil-limpiar');

  /// Texto de la acción «Limpiar filtros» (compartido con el estado vacío
  /// filtrado del panel para que queden consistentes).
  static String get textoLimpiar => textosActuales.pacLimpiarFiltros;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: claveBarra,
      padding: const EdgeInsets.all(AppTheme.espacioSm),
      decoration: BoxDecoration(
        color: AppTheme.paleta(context).fondoCaja,
        borderRadius: BorderRadius.circular(AppTheme.radio),
        border: Border.all(color: AppTheme.paleta(context).borde),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _dropdownEspecialidad(),
          const SizedBox(height: AppTheme.espacioSm),
          _botonRango(context),
          const SizedBox(height: AppTheme.espacioSm),
          // El selector de orden ocupa todo el ancho (pills + dirección);
          // «Limpiar» va debajo, a la derecha: cero overflow a 320px.
          _selectorOrden(),
          Align(alignment: Alignment.centerRight, child: _botonLimpiar()),
        ],
      ),
    );
  }

  /// Compone el filtro vigente cambiando solo lo indicado.
  FiltroHistorialReservas _con({
    int? especialidadId,
    bool cambiaEspecialidad = false,
    DateTime? desde,
    DateTime? hasta,
    bool cambiaRango = false,
    OrdenHistorial? orden,
  }) => (
    especialidadId: cambiaEspecialidad
        ? especialidadId
        : filtros?.especialidadId,
    desde: cambiaRango ? desde : filtros?.desde,
    hasta: cambiaRango ? hasta : filtros?.hasta,
    orden: orden ?? filtros?.orden,
  );

  /// Dropdown de especialidad (`CampoSelector` de la casa). Defensa: una
  /// especialidad filtrada sin par en el catálogo muestra su fallback
  /// «Especialidad `#<id>`» sin romper el dropdown (regla 1 de AGENTS.md).
  Widget _dropdownEspecialidad() {
    final valor = filtros?.especialidadId;
    final sinParEnCatalogo =
        valor != null &&
        !opcionesEspecialidad.any((opcion) => opcion.id == valor);
    return CampoSelector<int?>(
      key: claveEspecialidad,
      etiqueta: textosActuales.comunEspecialidad,
      valor: valor,
      items: [
        OpcionSelector<int?>(null, textosActuales.comunTodas),
        for (final opcion in opcionesEspecialidad)
          OpcionSelector<int?>(opcion.id, opcion.nombre),
        if (sinParEnCatalogo)
          OpcionSelector<int?>(valor, textosActuales.pacEspecialidadNumero(valor)),
      ],
      onChanged: opcionesEspecialidad.isEmpty
          ? null
          : (nuevoId) async => onAplicar(
              _con(especialidadId: nuevoId, cambiaEspecialidad: true),
            ),
    );
  }

  /// Rango de fechas con `showDateRangePicker` (helpText «Rango de la
  /// consulta»): la selección va 1:1 a `desde/hasta` inclusivos.
  Widget _botonRango(BuildContext context) {
    final desde = filtros?.desde;
    final hasta = filtros?.hasta;
    final hayRango = desde != null && hasta != null;
    final texto = hayRango
        ? '${formatearDiaMes(desde)} – ${formatearDiaMes(hasta)}'
        : textosActuales.pacTodasLasFechas;
    return OutlinedButton.icon(
      key: claveRangoFechas,
      icon: const Icon(Icons.date_range),
      label: Text(texto, maxLines: 1, overflow: TextOverflow.ellipsis),
      onPressed: () async {
        final primera = primeraFecha ?? DateTime(2000);
        final ultima = ultimaFecha ?? DateTime(2100);
        final rango = await showDateRangePicker(
          context: context,
          initialDateRange:
              hayRango && !desde.isBefore(primera) && !hasta.isAfter(ultima)
              ? DateTimeRange(start: desde, end: hasta)
              : null,
          firstDate: primera,
          lastDate: ultima,
          helpText: textosActuales.pacRangoConsulta,
        );
        if (rango == null) return; // cancelado: filtros intactos
        await onAplicar(
          _con(desde: rango.start, hasta: rango.end, cambiaRango: true),
        );
      },
    );
  }

  Widget _selectorOrden() => SelectorOrdenReservas(
    criterio: criterio,
    direccion: direccion,
    onCriterio: onCriterio,
    onDireccion: (nueva) async => onAplicar(_con(orden: nueva)),
  );

  /// «Limpiar filtros»: visible siempre, habilitado con [hayFiltrosActivos].
  Widget _botonLimpiar() {
    return TextButton.icon(
      key: claveLimpiar,
      icon: const Icon(Icons.filter_alt_off),
      label: Text(textoLimpiar),
      onPressed: hayFiltrosActivos ? () async => onLimpiar() : null,
    );
  }
}
