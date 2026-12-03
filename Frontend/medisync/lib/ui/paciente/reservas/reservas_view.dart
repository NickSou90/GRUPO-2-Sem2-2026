import 'package:flutter/material.dart';

import '../../componentes/banner_mensaje.dart';
import '../componentes/dialogo_cancelar_reserva.dart';
import '../../estilos/app_theme.dart';
import '../movil/presentacion_reserva.dart';
import '../movil/reservar_orden/componentes/fechas_es.dart';
import 'componentes/barra_filtros_reservas.dart';
import 'componentes/estado_vacio_reservas.dart';
import 'componentes/tarjeta_reserva.dart';
import 'reservas_view_model.dart';
import '../../../l10n/idioma_app.dart';
import '../../../l10n/fechas.dart' show fechaConDia;

/// Pestaña de escritorio «Reservas» del paciente (RF-10, plan web M2/M3):
/// tarjeta blanca centrada (maxWidth 760px, look&feel del mockup de
/// Historia Clínica) con título + subtítulo, segmento «Próximas/Pasadas»
/// (D2: el corte de fechas lo hace el backend), barra de filtros (M3),
/// heading de sección con badge contador y listado de
/// `TarjetaReserva`; banner de error con Reintentar encima del listado
/// (F5/F6: la lista previa NO se descarta al fallar). SOLO diseño de
/// escritorio — la cara móvil ya está (plan Móvil 5).
///
/// D10 — el VM llega INYECTADO y COMPARTIDO del shell (una única
/// instancia a nivel del router, como `NovedadesViewModel`): la vista no
/// lo construye ni compone su fuente. `initState` solo llama `montar()`,
/// que consulta SOLO la primera vez — regresar a la pestaña re-ataca el
/// mismo estado (lista/banner, solapa activa y filtros) con CERO
/// llamadas. La vista NO hace `dispose` del VM: su vida es la del shell.
///
/// Estilos 100% `AppTheme`, cero overflow de 320px a
/// 1280px+ (Expanded/FittedBox/Wrap), título propio dentro de la tarjeta
/// (no se usa `PaginaContenido.encabezado`).
class ReservasView extends StatefulWidget {
  const ReservasView({super.key, required this.modelo});

  /// VM compartido del shell (D10): única instancia viva mientras el
  /// router vive; el builder `vistaDeSeccionPaciente` se lo pasa armado
  /// con el repo `reservas` y el paciente de la sesión (RN-08).
  final ReservasViewModel modelo;

  @override
  State<ReservasView> createState() => _ReservasViewState();
}

class _ReservasViewState extends State<ReservasView> {
  late final ReservasViewModel _modelo = widget.modelo;

  @override
  void initState() {
    super.initState();
    // D10: la entrada del montaje del VM compartido. Si el VM nunca
    // consultó dispara la carga (una consulta); si ya está servido
    // (listo o error) NO reconsulta: el estado quedó intacto en el shell.
    _modelo.montar();
  }

  /// Pestañas del segmento (copia del mockup móvil, misma segmentación de
  /// estados con los tokens de la casa y `textoPestana*`).
  Widget _solapas() {
    Widget solapa(String etiqueta, VistaReservas valor) {
      final activa = _modelo.solapa == valor;
      return Expanded(
        child: InkWell(
          // Cambiar de pestaña RE-DERIVA el corte de fechas (D9) y
          // conserva especialidad/orden (M3): todo el camino vive en el VM.
          onTap: () => _modelo.cambiarSolapa(valor),
          borderRadius: BorderRadius.circular(AppTheme.radioCampo),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: AppTheme.paddingPillReserva,
            decoration: BoxDecoration(
              color: activa ? AppTheme.paleta(context).superficie : Colors.transparent,
              borderRadius: BorderRadius.circular(AppTheme.radioCampo),
              boxShadow: activa ? AppTheme.sombraPestanaActiva : null,
            ),
            alignment: Alignment.center,
            child: Text(
              etiqueta,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: activa
                  ? AppTheme.estiloConPaleta(
                      context,
                      AppTheme.textoPestanaActiva,
                    )
                  : AppTheme.textoPestanaInactiva,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(AppTheme.espacioXs),
      decoration: BoxDecoration(
        color: AppTheme.paleta(context).fondoControl,
        borderRadius: BorderRadius.circular(AppTheme.radioCampo),
        border: Border.all(color: AppTheme.paleta(context).borde),
      ),
      child: Row(
        children: [
          solapa(textosActuales.pacProximas, VistaReservas.proximas),
          solapa(textosActuales.pacPasadas, VistaReservas.pasadas),
        ],
      ),
    );
  }

  /// Heading de sección con badge contador (mockup: «11 consultas» pill
  /// tuft sobre primarioSuave; singular/plural es-UY).
  Widget _headingSeccion(int total) {
    return Row(
      children: [
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              _modelo.solapa == VistaReservas.proximas
                  ? textosActuales.pacReservasProximas
                  : textosActuales.pacReservasPasadas,
              style: AppTheme.tituloSeccion,
            ),
          ),
        ),
        Container(
          padding: AppTheme.paddingInsigniaContador,
          decoration: BoxDecoration(
            color: AppTheme.paleta(context).primarioSuave,
            borderRadius: BorderRadius.circular(AppTheme.radioInsignia),
          ),
          child: Text(
            textosActuales.pacReservasCantidad(total),
            style: AppTheme.estiloConPaleta(
              context,
              AppTheme.textoInsigniaContador,
            ),
          ),
        ),
      ],
    );
  }

  /// Banner de error (F5/F6) + acción Reintentar: mensaje `mensajeDeBackend`
  /// tal cual (RNF-09), encima del contenido — la lista previa queda.
  Widget _bannerError() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BannerMensaje(tipo: TipoBanner.error, texto: _modelo.error!),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: _modelo.reintentar,
            icon: const Icon(Icons.refresh),
            label: Text(textosActuales.comunReintentar),
          ),
        ),
      ],
    );
  }

  /// Banner de ÉXITO de la cancelación (RF-09): «La reserva fue
  /// cancelada.» — el VM lo limpia en la próxima consulta.
  Widget _bannerExito() =>
      BannerMensaje(tipo: TipoBanner.exito, texto: _modelo.avisoExito!);

  /// RF-09 — HOST de la confirmación de la fila: abre
  /// `DialogoCancelarReserva` con el detalle es-UY de la reserva (misma
  /// composición que el heading de `TarjetaReserva`). El `onConfirmar`
  /// delega en el VM (propaga `ApiError` → el diálogo muestra el
  /// `mensajeDeBackend` y queda abierto); con 204 el diálogo cierra y el
  /// VM pinta el aviso de éxito + refresca la solapa activa.
  Future<void> _confirmarCancelacion(VistaReserva vista) {
    return DialogoCancelarReserva.mostrar(
      context,
      tituloDetalle: _detalleDe(vista),
      onConfirmar: () => _modelo.cancelarReserva(reservaId: vista.reserva.id),
    );
  }

  /// Detalle es-UY de la fila para el diálogo (misma composición del
  /// heading de `TarjetaReserva`: fecha larga + hora cuando el transporte
  /// la trae — minuto ≠ 0 o franja de la tarde).
  String _detalleDe(VistaReserva vista) {
    final fecha = vista.reserva.fecha;
    final conHora = fecha.hour != 0 || fecha.minute != 0;
    return conHora
        ? diaYHora(fecha)
        : fechaConDia(fecha);
  }

  /// Estado vacío según pestaña y filtros (plan M2).
  Widget _estadoVacio() {
    final (titulo, hint) = switch (_modelo.solapa) {
      VistaReservas.proximas => (
        textosActuales.pacSinReservasProximas,
        textosActuales.pacSinReservasProximasDetalle,
      ),
      VistaReservas.pasadas =>
        _modelo.hayFiltrosActivos
            ? (
                textosActuales.pacSinReservasRango,
                textosActuales.pacSinReservasRangoDetalle,
              )
            : (
                textosActuales.pacSinReservasPasadas,
                textosActuales.pacSinReservasPasadasDetalle,
              ),
    };
    return EstadoVacioReservas(titulo: titulo, hint: hint);
  }

  /// Carga en vuelo SIN lista previa (primera consulta): bloque centrado
  /// que mime la tarjeta «Próxima consulta» del portal (spinner chico +
  /// copy de contexto, `textoDetalleMeta`) en vez del falso «vacío» de
  /// arranque — el usuario ve que algo está pasando dentro de la tarjeta.
  /// La barra fina queda afuera acá: con el bloque bastan las señales
  /// (misma señal del portal, sin duplicar indicadores).
  Widget _bloqueCargaInicial() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: AppTheme.iconoTamanoLugar,
          height: AppTheme.iconoTamanoLugar,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        const SizedBox(width: AppTheme.espacioSm),
        Flexible(
          child: Text(
            textosActuales.pacBuscandoReservas,
            style: AppTheme.textoDetalleMeta,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _modelo,
      builder: (context, _) {
        final reservas = _modelo.reservas;
        return Align(
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            primary: false,
            padding: const EdgeInsets.all(AppTheme.espacioLg),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppTheme.anchoTarjetaReservas,
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppTheme.paleta(context).superficie,
                    borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
                    border: Border.all(color: AppTheme.paleta(context).borde),
                    boxShadow: AppTheme.sombraTarjeta,
                  ),
                  padding: const EdgeInsets.all(AppTheme.espacioXl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        textosActuales.pacReservas,
                        textAlign: TextAlign.center,
                        style: AppTheme.tituloTarjetaModal,
                      ),
                      const SizedBox(height: AppTheme.espacioXs + 2),
                      Text(
                        textosActuales.pacReservasSubtitulo,
                        textAlign: TextAlign.center,
                        style: AppTheme.subtituloTarjetaModal,
                      ),
                      const SizedBox(height: AppTheme.espacioLg),
                      _solapas(),
                      const SizedBox(height: AppTheme.espacioMd),
                      BarraFiltrosReservas(model: _modelo),
                      const SizedBox(height: AppTheme.espacioLg),
                      _headingSeccion(reservas.length),
                      const SizedBox(height: AppTheme.espacioMd),
                      if (_modelo.avisoExito != null) ...[
                        _bannerExito(),
                        const SizedBox(height: AppTheme.espacioMd),
                      ],
                      if (_modelo.error != null) ...[
                        _bannerError(),
                        const SizedBox(height: AppTheme.espacioMd),
                      ],
                      // Tres ramas de la tarjeta (guard del portal + D4):
                      // 1) `cargando` SIN lista previa → bloque centrado
                      //    «Buscando sus reservas…» (nunca el falso vacío).
                      // 2) `cargando` CON lista previa (re-consulta por
                      //    filtro/refresco) → la lista SIGUE en pantalla
                      //    (D4: los datos previos no se descartan) con la
                      //    barra fina de refresco encima.
                      // 3) listo → vacío o listado de siempre.
                      if (_modelo.cargando && reservas.isEmpty)
                        _bloqueCargaInicial()
                      else ...[
                        if (_modelo.cargando)
                          const Padding(
                            padding: EdgeInsets.only(
                              bottom: AppTheme.espacioMd,
                            ),
                            child: LinearProgressIndicator(),
                          ),
                        if (reservas.isEmpty)
                          _estadoVacio()
                        else
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Gap `.consultas-lista` (0.875rem) entre
                              // tarjetas, cero en la última — mismo ritmo del
                              // listado del mockup.
                              for (final (indice, vista) in reservas.indexed)
                                Padding(
                                  key: ValueKey('reserva-${vista.codigo}'),
                                  padding: EdgeInsets.only(
                                    bottom: indice == reservas.length - 1
                                        ? 0
                                        : AppTheme.espacioListaConsultas,
                                  ),
                                  child: TarjetaReserva(
                                    vista: vista,
                                    // RF-09 web: reloj del VM para el
                                    // precheck del botón + HOST de la
                                    // confirmación (propia de la pestaña,
                                    // en AMBAS solapas).
                                    ahora: _modelo.ahora,
                                    onCancelar: () =>
                                        _confirmarCancelacion(vista),
                                  ),
                                ),
                            ],
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
