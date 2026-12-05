import 'package:flutter/material.dart';

import '../../../../data/repositories/accesos_historia_clinica_repo.dart';
import '../../../../data/repositories/consultas_repo.dart';
import '../../../../data/repositories/datos_demo_paciente.dart';
import '../../../../domain/models/filtro_historia_clinica.dart';
import '../../../estilos/app_theme.dart';
import '../../../componentes/campo_selector.dart';
import 'componentes/accesos_mi_historia.dart';
import 'componentes/alerta_nueva_consulta.dart';
import 'componentes/estado_vacio_consultas.dart';
import 'componentes/tarjeta_consulta_historia.dart';
import 'historia_clinica_movil_view_model.dart';
import '../../../../l10n/idioma_app.dart';

/// Pantalla de Historia Clínica del paciente (web y móvil, RF-12/RF-13, F1):
/// alerta info de notificación no leída (campana, una sola vez por sesión),
/// encabezado "Consultas realizadas" con hint "De la más reciente a la más
/// antigua" y badge contador "N consultas", tarjetas de consulta (ícono por
/// especialidad + badge verde "Realizada" + Fecha/Hora + Médico) con
/// colapsable de detalles, y estado vacío del mockup cuando no hay.
/// Muestra SOLO las consultas realizadas: el historial de reservas vive en
/// la pestaña «Reservas» (web y móvil), no acá.
/// Las tarjetas de consultas resuelven su DETALLE de forma lazy (RF-13,
/// plan Móvil 7 §5.4: `vm.consulta(id) ?? consulta` + spinner/mini-banner
/// por tile + `onExpandir` del VM), con «Fecha»/«Fecha y Hora» según
/// `traeHora` (§5.2).
///
/// Datos: la VISTA NUNCA instancia fuentes (§2.4 del plan Móvil 7 — B1):
/// [repositorio] recibe la ÚNICA instancia de consultas del shell
/// (`consultasHistoria` de `rutas_roles`, nacida de la fábrica
/// `crearConsultasRepo`); null ⇒ el default por DEFECTO el VM
/// (`?? crearConsultasRepo()`, idéntico patrón portal/hoja desde el plan
/// 5/6). [pacienteId] alimenta al mock (RN-08): null →
/// `pacienteDemoId`, la misma convención del VM de consultas. En producción
/// el mock SOLO existe con `MEDISYNC_DEMO=true` (decisión de fábrica) —
/// jamás montado por default acá.
class HistoriaClinicaMovilView extends StatefulWidget {
  const HistoriaClinicaMovilView({
    super.key,
    this.repositorio,
    this.pacienteId,
    this.mostrarEncabezadoPagina = false,
    this.repositorioAccesos,
  });

  /// Quién vio la historia (V19). `null` (demo/tests) no muestra el botón.
  final AccesosHistoriaClinicaRepository? repositorioAccesos;

  /// Fuente de consultas del paciente (RF-12/13/35, plan Móvil 7 §2.4/B1):
  /// la instancia del shell (`consultasHistoria`). null → el default del
  /// VM (`?? crearConsultasRepo()` toma el mando — HTTP por default).
  final ConsultasRepo? repositorio;

  /// Paciente de la lectura (RN-08): `usuarioId` de la sesión real que
  /// manda el shell; null → `pacienteDemoId` (demo/tests), como el VM de
  /// consultas. En HTTP el backend lo ignora (resuelve por token).
  final String? pacienteId;

  /// La navegación web no tiene un encabezado de página dentro del shell.
  final bool mostrarEncabezadoPagina;

  @override
  State<HistoriaClinicaMovilView> createState() =>
      _HistoriaClinicaMovilViewState();
}

class _HistoriaClinicaMovilViewState extends State<HistoriaClinicaMovilView> {
  late final HistoriaClinicaMovilViewModel _modelo;

  @override
  void initState() {
    super.initState();
    _modelo = HistoriaClinicaMovilViewModel(
      // Sin fallback mock acá (B1 — revisión plan Móvil 7): la vista pasa
      // el repo tal cual; con null toma el mando el DEFAULT del VM
      // (`?? crearConsultasRepo()` — idéntico patrón portal/hoja del plan
      // 5/6). El mock solo es la fábrica con `MEDISYNC_DEMO=true`.
      repositorio: widget.repositorio,
      pacienteId: widget.pacienteId ?? pacienteDemoId,
    );
    _modelo.addListener(_refrescar);
    _modelo.cargar();
  }

  @override
  void dispose() {
    _modelo.removeListener(_refrescar);
    _modelo.dispose();
    super.dispose();
  }

  void _refrescar() => setState(() {});

  Future<void> _seleccionarFecha({required bool desde}) async {
    final actual = desde ? _modelo.desdeFiltro : _modelo.hastaFiltro;
    final otra = desde ? _modelo.hastaFiltro : _modelo.desdeFiltro;
    final hoy = DateTime.now();
    final inicial = actual ?? otra ?? hoy;
    final fecha = await showDatePicker(
      context: context,
      initialDate: inicial,
      firstDate: desde ? DateTime(1900) : (otra ?? DateTime(1900)),
      lastDate: desde ? (otra ?? hoy) : hoy,
      helpText: desde ? textosActuales.pacFechaDesde : textosActuales.pacFechaHasta,
    );
    if (fecha == null || !mounted) return;
    await _modelo.actualizarFiltros(
      especialidadId: _modelo.especialidadIdFiltro,
      desde: desde ? fecha : _modelo.desdeFiltro,
      hasta: desde ? _modelo.hastaFiltro : fecha,
      orden: _modelo.orden,
    );
  }

  Future<void> _actualizarEspecialidad(int? especialidadId) =>
      _modelo.actualizarFiltros(
        especialidadId: especialidadId,
        desde: _modelo.desdeFiltro,
        hasta: _modelo.hastaFiltro,
        orden: _modelo.orden,
      );

  Future<void> _actualizarOrden(OrdenConsultasHistoria? orden) =>
      _modelo.actualizarFiltros(
        especialidadId: _modelo.especialidadIdFiltro,
        desde: _modelo.desdeFiltro,
        hasta: _modelo.hastaFiltro,
        orden: orden ?? _modelo.orden,
      );

  String _fechaCorta(DateTime? fecha) {
    if (fecha == null) return textosActuales.pacCualquierFecha;
    return '${fecha.day.toString().padLeft(2, '0')}/'
        '${fecha.month.toString().padLeft(2, '0')}/${fecha.year}';
  }

  @override
  Widget build(BuildContext context) {
    if (_modelo.cargando &&
        _modelo.consultas.isEmpty &&
        _modelo.error == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return SafeArea(
      top: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppTheme.anchoContenido),
          child: SingleChildScrollView(
            primary: false,
            // .msmov-content: padding 1rem y separación 1.25rem entre secciones
            // (igual que el portal del plan móvil 0).
            padding: const EdgeInsets.fromLTRB(
              AppTheme.espacioMd,
              AppTheme.espacioMd,
              AppTheme.espacioMd,
              AppTheme.espacioLg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.mostrarEncabezadoPagina) ...[
                  Text(
                    textosActuales.pacHistoriaClinica,
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                  const SizedBox(height: AppTheme.espacioSm),
                  Text(
                    textosActuales.pacHistoriaClinicaDescripcion,
                    style: AppTheme.descripcionPagina,
                  ),
                  const SizedBox(height: AppTheme.espacioLg),
                ],
                if (widget.repositorioAccesos case final accesos?) ...[
                  BotonAccesosMiHistoria(repositorio: accesos),
                  const SizedBox(height: AppTheme.espacioSm),
                ],
                // Contrato error/lista (revisión del plan 3): el banner se
                // muestra ENCIMA del contenido y NO lo reemplaza — la alerta,
                // el listado y el estado vacío siguen debajo con lo que haya.
                if (_modelo.error case final error?) ...[
                  _BannerError(
                    mensaje: error,
                    onReintentar: _modelo.reintentar,
                  ),
                  const SizedBox(height: AppTheme.espacioEntreSeccionesMovil),
                ],
                // .alert-info (una sola vez por sesión, bandera en el mock).
                if (_modelo.mensajeAlerta case final mensaje?) ...[
                  AlertaNuevaConsulta(mensaje: mensaje),
                  const SizedBox(height: AppTheme.espacioEntreSeccionesMovil),
                ],
                _encabezadoConsultas(),
                const SizedBox(height: AppTheme.espacioMd),
                _filtrosHistoria(),
                const SizedBox(height: AppTheme.espacioMd),
                if (_modelo.cargando) const LinearProgressIndicator(),
                if (_modelo.cargando)
                  const SizedBox(height: AppTheme.espacioSm),
                if (_modelo.consultas case final consultas
                    when consultas.isNotEmpty)
                  for (final (indice, consulta) in consultas.indexed)
                    Padding(
                      padding: EdgeInsets.only(
                        bottom: indice == consultas.length - 1
                            ? 0
                            : AppTheme.espacioListaConsultas,
                      ),
                      // Detalle lazy (RF-13, plan Móvil 7 §5.4/§4.2): la
                      // tarjeta recibe la ENRIQUECIDA si ya cargó
                      // (`vm.consulta(id) ?? consulta` congelado del plan),
                      // el spinner/mini-banner de ESTA tarjeta viajan por-id
                      // (error aislado — un detalle fallido no toca la lista)
                      // y `onExpandir` deja que el VM decida la consulta (su
                      // cache la hace idempotentemente barata). El resto del
                      // flujo (alerta/banner/vacío/badge) queda INTACTO.
                      child: TarjetaConsultaHistoria(
                        consulta: _modelo.consulta(consulta.id) ?? consulta,
                        onExpandir: () => _modelo.cargarDetalles(consulta.id),
                        cargandoDetalle: _modelo.cargandoDetalle(consulta.id),
                        errorDetalle: _modelo.errorDetalle(consulta.id),
                        onReintentarDetalle: () =>
                            _modelo.cargarDetalles(consulta.id),
                      ),
                    )
                else
                  const EstadoVacioConsultas(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _filtrosHistoria() => Card(
    child: Padding(
      padding: const EdgeInsets.all(AppTheme.espacioMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(textosActuales.pacBuscarConsultas, style: AppTheme.tituloSeccion),
          const SizedBox(height: AppTheme.espacioSm),
          CampoSelector<int?>(
            etiqueta: textosActuales.pacEspecialidadMedico,
            textoVacio: textosActuales.pacTodasEspecialidades,
            valor: _modelo.especialidadIdFiltro,
            items: [
              OpcionSelector<int?>(null, textosActuales.pacTodasEspecialidades),
              for (final especialidad in _modelo.especialidades)
                OpcionSelector<int?>(especialidad.id, especialidad.nombre),
            ],
            onChanged: _actualizarEspecialidad,
          ),
          const SizedBox(height: AppTheme.espacioSm),
          Wrap(
            spacing: AppTheme.espacioSm,
            runSpacing: AppTheme.espacioSm,
            children: [
              OutlinedButton.icon(
                onPressed: () => _seleccionarFecha(desde: true),
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text(textosActuales.pacDesdeDato(_fechaCorta(_modelo.desdeFiltro))),
              ),
              OutlinedButton.icon(
                onPressed: () => _seleccionarFecha(desde: false),
                icon: const Icon(Icons.event_outlined),
                label: Text(textosActuales.pacHastaDato(_fechaCorta(_modelo.hastaFiltro))),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.espacioSm),
          CampoSelector<OrdenConsultasHistoria>(
            etiqueta: textosActuales.pacOrdenarPorFecha,
            valor: _modelo.orden,
            items: [
              OpcionSelector(
                OrdenConsultasHistoria.descendente,
                textosActuales.pacMasRecientes,
              ),
              OpcionSelector(
                OrdenConsultasHistoria.ascendente,
                textosActuales.pacMasAntiguas,
              ),
            ],
            onChanged: _actualizarOrden,
          ),
          if (_modelo.especialidadIdFiltro != null ||
              _modelo.desdeFiltro != null ||
              _modelo.hastaFiltro != null) ...[
            const SizedBox(height: AppTheme.espacioXs),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _modelo.actualizarFiltros(
                  especialidadId: null,
                  desde: null,
                  hasta: null,
                  orden: _modelo.orden,
                ),
                icon: const Icon(Icons.filter_alt_off_outlined),
                label: Text(textosActuales.pacLimpiarFiltros),
              ),
            ),
          ],
        ],
      ),
    ),
  );

  /// Encabezado del listado (.consultas-heading): título + hint a la
  /// izquierda y badge contador "N consultas" a la derecha.
  Widget _encabezadoConsultas() {
    final cantidad = _modelo.consultas.length;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                textosActuales.pacConsultasRealizadas,
                style: AppTheme.estiloConPaleta(
                  context,
                  AppTheme.tituloSeccionConsultasMovil,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                textosActuales.pacDeMasReciente,
                style: AppTheme.estiloConPaleta(
                  context,
                  AppTheme.textoHintMovil,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppTheme.espacioSm),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.espacioMd,
            vertical: AppTheme.espacioXs + 2,
          ),
          decoration: BoxDecoration(
            color: AppTheme.paleta(context).primarioSuave,
            borderRadius: BorderRadius.circular(AppTheme.radioInsignia),
          ),
          child: Text(
            textosActuales.pacConsultasCantidad(cantidad),
            maxLines: 1,
            style: AppTheme.estiloConPaleta(
              context,
              AppTheme.textoInsigniaContador,
            ),
          ),
        ),
      ],
    );
  }
}

/// Banner del estado error(banner) (§5): caja `peligroSuave` con texto
/// `peligro` y acción "Reintentar". Sin sombras ni colores hardcodeados.
class _BannerError extends StatelessWidget {
  const _BannerError({required this.mensaje, required this.onReintentar});

  final String mensaje;
  final VoidCallback onReintentar;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppTheme.espacioMd),
      decoration: BoxDecoration(
        color: esquema.errorContainer,
        borderRadius: BorderRadius.circular(AppTheme.radio),
        border: Border.all(color: esquema.error),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.error_outline,
                size: AppTheme.iconoTamanoTab,
                color: esquema.onErrorContainer,
              ),
              const SizedBox(width: AppTheme.espacioAcceso),
              Expanded(
                child: Text(
                  mensaje,
                  style: AppTheme.textoBannerPeligroMovil.copyWith(
                    color: esquema.onErrorContainer,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.espacioSm),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onReintentar,
              icon: const Icon(Icons.refresh, size: AppTheme.iconoTamanoTab),
              label: Text(textosActuales.comunReintentar),
            ),
          ),
        ],
      ),
    );
  }
}
