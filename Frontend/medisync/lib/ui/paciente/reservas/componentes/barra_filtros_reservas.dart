import 'package:flutter/material.dart';

import '../../../../domain/models/filtro_historial.dart';
import '../../../componentes/campo_selector.dart';
import '../../../estilos/app_theme.dart';
import '../../movil/reservar_orden/componentes/fechas_es.dart';
import '../reservas_view_model.dart';

/// Barra de filtros del historial web «Reservas» (RF-10, plan web M3):
/// aplica SIEMPRE a la pestaña activa. Dropdown de especialidad («Todas» +
/// catálogo del MISMO repo por contexto — D5; sin catálogo se deshabilita),
/// date pickers de `desde`/`hasta` (Material `showDatePicker`; los bordes
/// del picker se congelan en el corte de la pestaña D2 para no ofrecer
/// estados imposibles), pills de orden (D3: el default de la pestaña
/// aparece activo sin haber consultado) y «Limpiar filtros».
///
/// Variaciones del record `FiltroHistorialReservas` (congelado §8) se
/// componen de los filtros VIGENTES del VM y cada control dispara UNA
/// consulta (VM F5, igual que `FiltrosPasadas` del móvil). Tokens SOLO de
/// `AppTheme`; responsividad: bajo 640px la fila de controles se apila
/// (D7, AGENTS regla 5).
class BarraFiltrosReservas extends StatelessWidget {
  const BarraFiltrosReservas({super.key, required this.model});

  /// ViewModel observado por la vista: estados + acciones (misma instancia
  /// que el listado — la barra llama, la vista re-renderiza).
  final ReservasViewModel model;

  // — Claves de verificación (widget tests M3) —
  /// Dropdown de especialidad.
  static const claveEspecialidad = Key('filtros-reservas-especialidad');

  /// Botón del date picker de `desde`.
  static const claveDesde = Key('filtros-reservas-desde');

  /// Botón del date picker de `hasta`.
  static const claveHasta = Key('filtros-reservas-hasta');

  /// Pill «Recientes primero» (orden DESC).
  static const claveOrdenRecientes = Key('filtros-reservas-orden-recientes');

  /// Pill «Más antiguas primero» (orden ASC).
  static const claveOrdenAntiguas = Key('filtros-reservas-orden-antiguas');

  /// Botón «Limpiar filtros».
  static const claveLimpiar = Key('filtros-reservas-limpiar');

  /// Texto de la acción «Limpiar filtros» (mismo copy que la barra móvil).
  static const textoLimpiar = 'Limpiar filtros';

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Umbral de apilado (D7): filtros de fila → columna bajo 640px.
        final apilado = constraints.maxWidth < 640;
        final primero = apilado ? CrossAxisAlignment.stretch : null;
        Widget especialidad = _dropdownEspecialidad();
        Widget desde = _selectorDesde(context);
        Widget hasta = _selectorHasta(context);
        return Container(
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
              apilado
                  ? Column(
                      crossAxisAlignment: primero!,
                      children: [
                        especialidad,
                        const SizedBox(height: AppTheme.espacioSm),
                        desde,
                        const SizedBox(height: AppTheme.espacioSm),
                        hasta,
                      ],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: especialidad),
                        const SizedBox(width: AppTheme.espacioSm),
                        Expanded(child: desde),
                        const SizedBox(width: AppTheme.espacioSm),
                        Expanded(child: hasta),
                      ],
                    ),
              const SizedBox(height: AppTheme.espacioSm),
              apilado
                  ? Column(
                      crossAxisAlignment: primero!,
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

  /// Dropdown de especialidad (D5): «Todas» + catálogo por contexto; sin
  /// catálogo (opciones vacías) deshabilitado. Defensa: un filtro con id
  /// sin par muestra el fallback «Especialidad `#<id>`» sin crashear
  /// (regla 1).
  Widget _dropdownEspecialidad() {
    final opciones = model.opcionesEspecialidad;
    final valor = model.especialidadSeleccionada;
    final sinParEnCatalogo =
        valor != null && !opciones.any((opcion) => opcion.id == valor);
    return CampoSelector<int?>(
      key: claveEspecialidad,
      etiqueta: 'Especialidad',
      valor: valor,
      items: [
        const OpcionSelector<int?>(null, 'Todas'),
        for (final opcion in opciones)
          OpcionSelector<int?>(opcion.id, opcion.nombre),
        if (sinParEnCatalogo) OpcionSelector<int?>(valor, 'Especialidad #$valor'),
      ],
      onChanged: opciones.isEmpty
          ? null
          : (nuevoId) async => model.cambiarEspecialidad(nuevoId),
    );
  }

  /// Date picker de `desde` con la decoración de campo de la casa (tema de
  /// inputs). El rango picker está acotado al corte D2 de la pestaña:
  /// «Próximas» desde hoy; «Pasadas» hasta ayer. Sin selección muestra
  /// «Todas» (el corte de la pestaña es el default).
  Widget _selectorDesde(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppTheme.altoTapMinimo),
      child: InkWell(
        key: claveDesde,
        borderRadius: BorderRadius.circular(AppTheme.radioCampo),
        onTap: () async {
          final hoy = model.solapa == VistaReservas.proximas
              ? DateTime.now()
              : DateTime.now().subtract(const Duration(days: 1));
          final fecha = await showDatePicker(
            context: context,
            initialDate: _desdePicker ?? hoy,
            firstDate: model.solapa == VistaReservas.proximas ? hoy : DateTime(2000),
            lastDate: model.solapa == VistaReservas.pasadas
                ? hoy
                : DateTime(2100),
            helpText: 'Desde',
          );
          if (fecha != null) await model.cambiarDesde(fecha);
        },
        child: InputDecorator(
          decoration: const InputDecoration(
            labelText: 'Desde',
            prefixIcon: Icon(Icons.calendar_today),
          ),
          child: Text(
            _desdePicker == null
                ? 'Todas'
                : formatearDiaMes(_desdePicker!),
            style: AppTheme.textoCampoBloqueado,
          ),
        ),
      ),
    );
  }

  /// Date picker de `hasta` (simétrico al de `desde`).
  Widget _selectorHasta(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppTheme.altoTapMinimo),
      child: InkWell(
        key: claveHasta,
        borderRadius: BorderRadius.circular(AppTheme.radioCampo),
        onTap: () async {
          final hoy = model.solapa == VistaReservas.proximas
              ? DateTime.now()
              : DateTime.now().subtract(const Duration(days: 1));
          final fecha = await showDatePicker(
            context: context,
            initialDate: _hastaPicker ?? hoy,
            firstDate: model.solapa == VistaReservas.proximas ? hoy : DateTime(2000),
            lastDate: model.solapa == VistaReservas.pasadas
                ? hoy
                : DateTime(2100),
            helpText: 'Hasta',
          );
          if (fecha != null) await model.cambiarHasta(fecha);
        },
        child: InputDecorator(
          decoration: const InputDecoration(
            labelText: 'Hasta',
            prefixIcon: Icon(Icons.calendar_today),
          ),
          child: Text(
            _hastaPicker == null ? 'Todas' : formatearDiaMes(_hastaPicker!),
            style: AppTheme.textoCampoBloqueado,
          ),
        ),
      ),
    );
  }

  /// Accesores de lectura de los primeros (sin estado local: la barra es
  /// Stateless y vive del VM).
  DateTime? get _desdePicker => model.desdeSeleccionada;
  DateTime? get _hastaPicker => model.hastaSeleccionada;

  /// Pills de orden (estilo segmented del design system): el ORDEN
  /// efectivo aparece activo (el elegido, o el default D3 de la pestaña).
  Widget _pillsOrden() {
    final vigente = model.ordenEfectivo;
    Widget pildora(String etiqueta, OrdenHistorial valor, Key clave) {
      final activa = vigente == valor;
      return Expanded(
        child: InkWell(
          key: clave,
          onTap: () async => model.cambiarOrden(valor),
          borderRadius: BorderRadius.circular(AppTheme.radioCampo),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            constraints: const BoxConstraints(
              minHeight: AppTheme.altoTapMinimo,
            ),
            padding: AppTheme.paddingPillReserva,
            decoration: BoxDecoration(
              color: activa ? AppTheme.superficie : Colors.transparent,
              borderRadius: BorderRadius.circular(AppTheme.radioCampo),
            ),
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                etiqueta,
                maxLines: 1,
                textAlign: TextAlign.center,
                style: activa
                    ? AppTheme.textoPestanaActiva
                    : AppTheme.textoPestanaInactiva,
              ),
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

  /// «Limpiar filtros»: habilitado cuando el usuario movió algo (vuelve a
  /// los defaults D2/D3 CON consulta — en web no hay semilla local).
  Widget _botonLimpiar() {
    return OutlinedButton.icon(
      key: claveLimpiar,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppTheme.textoBotonSecundario,
        side: const BorderSide(color: AppTheme.bordeBotonSecundario),
      ),
      icon: const Icon(Icons.filter_alt_off),
      label: const Text(textoLimpiar, overflow: TextOverflow.ellipsis),
      onPressed: model.hayFiltrosActivos ? model.limpiarFiltros : null,
    );
  }
}
