// Barra de filtros de la solapa «Pasadas» de la hoja «Mis reservas»
// (RF-10, plan Móvil 5 §6 M3). Es un HIJO de la hoja (mismo maxWidth
// 414px de `AppTheme.anchoTarjetaAuthMovil`), NO un modal nuevo.
//
// La vista nunca toca HTTP (patrón de la casa): cada control compone el
// record `FiltroHistorialReservas` a partir de los filtros VIGENTES del
// `MisReservasMovilViewModel` (§5.3) y llama `aplicarFiltros` — ÚNICO
// camino al repo. Tokens SOLO de `AppTheme` (regla 2 de AGENTS.md).

import 'package:flutter/material.dart';

import '../../../../domain/models/filtro_historial.dart';
import '../../../componentes/campo_selector.dart';
import '../../../estilos/app_theme.dart';
import '../reservar_orden/componentes/fechas_es.dart';
import 'mis_reservas_movil_view_model.dart';

/// Barra de filtros del historial de «Pasadas»: dropdown de especialidad
/// («Todas» + `vm.opcionesEspecialidad` del catálogo por contexto; sin
/// catálogo se deshabilita), rango de fechas con `showDateRangePicker`
/// (helpText «Rango de la consulta», mapea 1:1 a los `desde/hasta`
/// inclusivos del backend), orden en mini-pills «Recientes primero /
/// Más antiguas primero» (DESC default del backend, estilo
/// `_solapasReservas` de la hoja) y «Limpiar filtros» (habilitado con
/// `vm.hayFiltrosActivos`).
///
/// Ergonomía §6/notas de M3: targets ≥48px (el tema de la casa ya impone
/// `minimumSize 48×48` en los botones y las pills usan
/// `AppTheme.altoTapMinimo`); cuando `maxWidth < 360` el bloque orden +
/// limpiar se APILA en columna (AGENTS regla 5: cero overflow en 320px).
class FiltrosPasadas extends StatelessWidget {
  const FiltrosPasadas({super.key, required this.model});

  /// ViewModel de la solapa «Pasadas» (el mismo de la hoja, observado por
  /// el `ListenableBuilder` de la vista): estados + acciones §5.3.
  final MisReservasMovilViewModel model;

  // — Claves de verificación (M4/M5 y widget tests) —
  /// Contenedor raíz de la barra.
  static const claveBarra = Key('filtros-pasadas-barra');

  /// Dropdown de especialidad («Todas» + catálogo por contexto).
  static const claveEspecialidad = Key('filtros-pasadas-especialidad');

  /// Botón que abre `showDateRangePicker` (rango desde/hasta).
  static const claveRangoFechas = Key('filtros-pasadas-rango-fechas');

  /// Mini-pill «Recientes primero» (orden DESC, default del backend).
  static const claveOrdenRecientes = Key('filtros-pasadas-orden-recientes');

  /// Mini-pill «Más antiguas primero» (orden ASC).
  static const claveOrdenAntiguas = Key('filtros-pasadas-orden-antiguas');

  /// Botón «Limpiar filtros» de la barra (habilitado con
  /// `vm.hayFiltrosActivos`; vuelve a semilla SIN consulta). El botón del
  /// estado vacío filtrado vive en `hoja_reservas.dart` con SU propia
  /// clave (`filtros-pasadas-limpiar-vacio`).
  static const claveLimpiar = Key('filtros-pasadas-limpiar');

  /// Texto de la acción «Limpiar filtros» (compartido con el estado
  /// vacío filtrado de la hoja para que queden consistentes).
  static const textoLimpiar = 'Limpiar filtros';

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Umbral de apilado (notas M3): 320px apila, 360px ya no.
        final apilado = constraints.maxWidth < 360;
        return Container(
          key: claveBarra,
          padding: const EdgeInsets.all(AppTheme.espacioSm),
          decoration: BoxDecoration(
            color: AppTheme.fondoCaja,
            borderRadius: BorderRadius.circular(AppTheme.radio),
            border: Border.all(color: AppTheme.borde),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _dropdownEspecialidad(),
              const SizedBox(height: AppTheme.espacioSm),
              _botonRango(context),
              const SizedBox(height: AppTheme.espacioSm),
              // Fila de orden + «Limpiar filtros»: apilada en angostas (<360px).
              apilado
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _pillsOrden(),
                        const SizedBox(height: AppTheme.espacioSm),
                        _botonLimpiar(),
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(child: _pillsOrden()),
                        const SizedBox(width: AppTheme.espacioMd),
                        _botonLimpiar(),
                      ],
                    ),
            ],
          ),
        );
      },
    );
  }

  /// Dropdown de especialidad, con el estilo de campo de la casa
  /// (`CampoSelector`): valor vigente (`vm.filtros?.especialidadId`) o
  /// «Todas» (null); opciones de `vm.opcionesEspecialidad` (catálogo por
  /// contexto). Sin catálogo (lista vacía) ⇒ deshabilitado (§6 M3).
  Widget _dropdownEspecialidad() {
    final opciones = model.opcionesEspecialidad;
    final valor = model.filtros?.especialidadId;
    // Defensa: una especialidad filtrada sin par en el catálogo muestra
    // su fallback «Especialidad #<id>» y NO crashea el assert del
    // dropdown — misma lógica de fallbacks que `VistaReserva` (regla 1
    // de AGENTS.md).
    final sinParEnCatalogo =
        valor != null && !opciones.any((opcion) => opcion.id == valor);
    return CampoSelector<int?>(
      key: claveEspecialidad,
      etiqueta: 'Especialidad',
      valor: valor,
      items: [
        const OpcionSelector<int?>(null, 'Todas'),
        for (final opcion in opciones) OpcionSelector<int?>(opcion.id, opcion.nombre),
        if (sinParEnCatalogo) OpcionSelector<int?>(valor, 'Especialidad #$valor'),
      ],
      // Sin catálogo no hay opciones → deshabilitado (§6 M3).
      onChanged: opciones.isEmpty
          ? null
          : (nuevoId) async {
              await model.aplicarFiltros((
                especialidadId: nuevoId,
                desde: model.filtros?.desde,
                hasta: model.filtros?.hasta,
                orden: model.filtros?.orden,
              ));
            },
    );
  }

  /// Rango de fechas: botón que abre `showDateRangePicker` con helpText
  /// «Rango de la consulta»; la selección va 1:1 a `desde/hasta`
  /// INCLUSIVOS del backend (§5.1). El texto de la selección usa
  /// `formatearDiaMes` (fechas_es): «5 de noviembre – 20 de noviembre».
  Widget _botonRango(BuildContext context) {
    final desde = model.filtros?.desde;
    final hasta = model.filtros?.hasta;
    final hayRango = desde != null && hasta != null;
    final texto = hayRango
        ? '${formatearDiaMes(desde)} – ${formatearDiaMes(hasta)}'
        : 'Todas las fechas';
    return OutlinedButton.icon(
      key: claveRangoFechas,
      icon: const Icon(Icons.date_range),
      label: Text(texto, maxLines: 1, overflow: TextOverflow.ellipsis),
      onPressed: () async {
        final rango = await showDateRangePicker(
          context: context,
          initialDateRange: hayRango ? DateTimeRange(start: desde, end: hasta) : null,
          // Bordes generosos y deterministas: cualquier historial real
          // entra. El 400 del orden/rango no es alcanzable por acá (§5.1).
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
          helpText: 'Rango de la consulta',
        );
        if (rango == null) return; // cancelado: filtros intactos
        // El picker entrega las fechas a medianoche (parte-date); el
        // filtro compara por día INCLUSIVO — mapeo directo.
        await model.aplicarFiltros((
          especialidadId: model.filtros?.especialidadId,
          desde: rango.start,
          hasta: rango.end,
          orden: model.filtros?.orden,
        ));
      },
    );
  }

  /// Mini-pills de orden (2 opciones), estilo `_solapasReservas` de la
  /// hoja: contenedor `fondoControl` con borde; la activa lleva
  /// `superficie` + `textoPestanaActiva`. El orden VIGENTE es el de los
  /// filtros; sin filtros, el default del backend (DESC — «recientes»
  /// aparece activo sin pasar por el repo).
  Widget _pillsOrden() {
    final vigente = model.filtros?.orden ?? OrdenHistorial.descendente;
    Widget pildora(String etiqueta, OrdenHistorial valor, Key clave) {
      final activa = vigente == valor;
      return Expanded(
        child: InkWell(
          key: clave,
          onTap: () async {
            await model.aplicarFiltros((
              especialidadId: model.filtros?.especialidadId,
              desde: model.filtros?.desde,
              hasta: model.filtros?.hasta,
              orden: valor,
            ));
          },
          borderRadius: BorderRadius.circular(AppTheme.radioCampo),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            constraints: const BoxConstraints(minHeight: AppTheme.altoTapMinimo),
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.espacioSm),
            decoration: BoxDecoration(
              color: activa ? AppTheme.superficie : Colors.transparent,
              borderRadius: BorderRadius.circular(AppTheme.radioCampo),
            ),
            alignment: Alignment.center,
            child: Text(
              etiqueta,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: activa
                  ? AppTheme.textoPestanaActiva
                  : AppTheme.textoPestanaInactiva,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(AppTheme.espacioXs),
      decoration: BoxDecoration(
        color: AppTheme.fondoControl,
        borderRadius: BorderRadius.circular(AppTheme.radioCampo),
        border: Border.all(color: AppTheme.borde),
      ),
      child: Row(
        children: [
          pildora(
            'Recientes primero',
            OrdenHistorial.descendente,
            claveOrdenRecientes,
          ),
          pildora(
            'Más antiguas primero',
            OrdenHistorial.ascendente,
            claveOrdenAntiguas,
          ),
        ],
      ),
    );
  }

  /// «Limpiar filtros»: visible SIEMPRE, habilitado solo con
  /// `vm.hayFiltrosActivos` (§5.3) — vuelve a la semilla SIN consulta.
  Widget _botonLimpiar() {
    return TextButton.icon(
      key: claveLimpiar,
      icon: const Icon(Icons.filter_alt_off),
      label: const Text(textoLimpiar),
      onPressed: model.hayFiltrosActivos
          ? () async {
              await model.limpiarFiltros();
            }
          : null,
    );
  }
}
