import 'package:flutter/material.dart';

import '../../../../../domain/models/consulta_clinica.dart';
import '../../../../../ui/componentes/avatar_usuario.dart';
import '../../../../../ui/estilos/app_theme.dart';
import '../../componentes/tarjeta_consulta.dart';
import 'item_detalle_clinico.dart';
import '../../../../../l10n/idioma_app.dart';

/// Mapeo de ícono por especialidad (F1, `iconoPorEspecialidad` del
/// script.js, con Material Icons): oftalm → ojo (visibility);
/// psico/psiqui → corazón-diálogo (volunteer_activism, el ícono más
/// próximo del set de Material); pediat → globo-corazón (child_care,
/// equivalente por significado); uro → monitor_heart (corazón con pulso,
/// lo más cercano al "activity" del mock); cardio → corazón (favorite);
/// default → clipboard (assignment).
IconData iconoPorEspecialidad(String especialidad) {
  final esp = especialidad.toLowerCase();
  if (esp.contains('oftalm')) return Icons.visibility;
  if (esp.contains('psico') || esp.contains('psiqui')) {
    return Icons.volunteer_activism;
  }
  if (esp.contains('pediat')) return Icons.child_care;
  if (esp.contains('uro')) return Icons.monitor_heart;
  if (esp.contains('cardio')) return Icons.favorite;
  // bi-clipboard2-pulse: el ícono de la propia tab "Historia".
  return Icons.assignment;
}

/// Insignia verde del estado "Realizada" (bg-success-subtle del mockup;
/// el texto usa el token verde `textoInsigniaConsulta` del plan móvil 0).
Widget insigniaRealizada(ColorScheme esquema) => Container(
  padding: const EdgeInsets.symmetric(
    horizontal: AppTheme.espacioMd,
    vertical: AppTheme.espacioXs + 2,
  ),
  decoration: BoxDecoration(
    color: esquema.tertiaryContainer,
    borderRadius: BorderRadius.circular(AppTheme.radioInsignia),
  ),
  child: Text(
    textosActuales.pacRealizada,
    maxLines: 1,
    style: AppTheme.textoInsigniaConsulta.copyWith(
      color: esquema.onTertiaryContainer,
    ),
  ),
);

/// true si el texto de un campo clínico es presentable (no null ni blancos).
bool conTexto(String? texto) => texto != null && texto.trim().isNotEmpty;

/// Los detalles clínicos PRESENTES de una consulta, con sus etiquetas e
/// íconos (hasta 4, mockup): se muestran solo los campos con contenido.
List<Widget> itemsDetallesClinicos(ConsultaClinica consulta) {
  final presentes = [
    for (final detalle in detallesClinicosDe(consulta))
      if (conTexto(detalle.texto)) detalle,
  ];
  return [
    for (final (indice, detalle) in presentes.indexed)
      Padding(
        // Último ítem sin separación (el tile ya separa con su padding).
        padding: EdgeInsets.only(
          bottom: indice == presentes.length - 1
              ? 0
              : AppTheme.espacioEntreDatos,
        ),
        child: ItemDetalleClinico(
          etiqueta: detalle.etiqueta,
          texto: detalle.texto!,
          icono: detalle.icono,
        ),
      ),
  ];
}

/// Tarjeta de consulta realizada de la Historia Clínica (`.consulta-card`,
/// F1): encabezado con ícono por especialidad + badge verde "Realizada",
/// datos en dos columnas (Fecha y Hora —o solo «Fecha»— / Médico) y
/// colapsable expandable "Ver detalles clínicos" con hasta 4 ítems
/// condicionales. Se apoya en `TarjetaConsulta.formatearFechaLarga` (mismo
/// formato de fecha larga del plan móvil 0: "jueves 24 de septiembre,
/// 10:30 h").
///
/// ⇄ PLAN MÓVIL 7 (§5.2/§5.4): la fecha respeta `consulta.traeHora` — con
/// `true` (demo/mock: hora real) queda «Fecha y Hora» con la fecha larga
/// COMPLETA de siempre; con `false` (HTTP RF-12/13: LocalDate part-date)
/// etiqueta «Fecha» y muestra LO MISMO SIN la parte de la hora — **jamás
/// "00:00 h"** (sería inventar un dato). El DETALLE
/// es lazy: [onExpandir] avisa al VM la primera vez que el tile se abre
/// (el VM es idempotente y cache por id — puede sonar n veces de riesgo
/// cero); mientras [cargandoDetalle] el tile muestra el indicador chico;
/// si el detalle FALLÓ, el mini-banner `peligro` con «Reintentar» (por
/// [onReintentarDetalle], aislado de las demás tarjetas); al abrir un tile
/// cuyo detalle ya resolvió SIN campos, muestra la caja mini «Sin
/// detalles clínicos registrados.» (vacío del tile, §5.4).
///
/// CHEVRON (regla congelada de la decisión del M3, fiel a §5.4): visible
/// si `consulta.tieneDetallesClinicos` (demo, como siempre) O si
/// `traeHora == false` (HTTP: el listado no trae campos clínicos —
/// expandir es la ÚNICA forma de saberlos, así el tile FUERA de los
/// datos-base está disponible). Con la enriquecida ya cargada la regla
/// muestraIgual (traeHora sigue false), y los campos llenan el tile.
///
/// Es StatefulWidget solo para el chevron propio: la rotación de ~0.2s usa
/// el token `AppTheme.duracionChevronDetalle` (ExpansionTile no expone la
/// duración de su animación; con `trailing` la contralomos nosotros).
class TarjetaConsultaHistoria extends StatefulWidget {
  const TarjetaConsultaHistoria({
    super.key,
    required this.consulta,
    this.onExpandir,
    this.cargandoDetalle = false,
    this.errorDetalle,
    this.onReintentarDetalle,
  });

  final ConsultaClinica consulta;

  /// Al ABRISE de nuevo el tile: consulta del detalle (má. el VM ya lo
  /// tiene, es idempotente). null (default) = modo demo instantáneo SIN
  /// spinner (los campos ya viajan en la consulta).
  final VoidCallback? onExpandir;

  /// El detalle DEL id está en vuelo → indicador chico en el tile (§5.4).
  final bool cargandoDetalle;

  /// El detalle DEL id falló → mini-banner `peligro` con «Reintentar»
  /// (mensaje `mensajeDeBackend` tal cual — RNF-09; solo esta tarjeta).
  final String? errorDetalle;

  /// Callback del «Reintentar» del mini-banner del tile (redispara la
  /// consulta del detalle del MISMO id en el VM). Separado de [onExpandir]
  /// por decisión del M3 (un propósito por callback — ver batería).
  final VoidCallback? onReintentarDetalle;

  /// «jueves 24 de septiembre,» — la fecha larga SIN ESPIGADura de hora
  /// (§5.2): DERIVADA del mismo `formatearFechaLarga` (cero lógica de
  /// fechas nueva; el corte por la PRIMERA coma es seguro: el formato
  /// nunca tiene otras comas).
  static String _fechaSinHora(DateTime fecha) =>
      TarjetaConsulta.formatearFechaLarga(fecha).split(',').first;

  @override
  State<TarjetaConsultaHistoria> createState() =>
      _TarjetaConsultaHistoriaState();
}

class _TarjetaConsultaHistoriaState extends State<TarjetaConsultaHistoria> {
  /// Estado del colapsable para rotar el chevron propio.
  bool _expandido = false;

  @override
  Widget build(BuildContext context) {
    final consulta = widget.consulta;
    final esquema = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.only(bottom: AppTheme.espacioXs + 2),
      decoration: BoxDecoration(
        color: AppTheme.paleta(context).superficie,
        borderRadius: BorderRadius.circular(AppTheme.radio),
        border: Border.all(color: AppTheme.paleta(context).borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Encabezado (".consulta-heading": ícono + especialidad + badge).
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.espacioMd,
              AppTheme.espacioMd,
              AppTheme.espacioMd,
              AppTheme.espacioSm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Icon(
                      iconoPorEspecialidad(consulta.especialidad),
                      size: AppTheme.iconoTamanoTileChico,
                      color: AppTheme.paleta(context).primario,
                    ),
                    const SizedBox(width: AppTheme.espacioAcceso),
                    Expanded(
                      child: Text(
                        consulta.especialidad,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.estiloConPaleta(
                          context,
                          AppTheme.textoEspecialidadConsulta,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppTheme.espacioAcceso),
                    insigniaRealizada(esquema),
                  ],
                ),
                // Datos esenciales en 2 columnas ("Fecha y Hora" / "Médico");
                // ambas se reparten el ancho a mitades fijas como en el
                // mockup. El médico corta a 2 líneas para no desbordar.
                const SizedBox(height: AppTheme.espacioSm),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // §5.2: «Fecha y Hora» (demo, hora real) vs
                          // «Fecha» (HTTP, LocalDate — sin hora inventada).
                          // `estiloConPaleta` (regla de la casa, igual que
                          // la especialidad arriba): en OSCURO remapea el
                          // token a `paleta.textoSecundario` (gris claro
                          // 0xFFB1BED0, legible sobre la superficie oscura)
                          // — crudo quedaba el 0xFF607797 de claro, ilegible.
                          Text(
                            consulta.traeHora ? textosActuales.pacFechaYHoraEtiqueta : textosActuales.comunFecha,
                            style: AppTheme.estiloConPaleta(
                              context,
                              AppTheme.textoEtiquetaInformacion,
                            ),
                          ),
                          Text(
                            // Misma leyenda de fecha larga; con HTTP se
                            // muestra SIN la parte «, HH:MM h» (§5.2).
                            consulta.traeHora
                                ? TarjetaConsulta.formatearFechaLarga(
                                    consulta.fecha,
                                  )
                                : TarjetaConsultaHistoria._fechaSinHora(
                                    consulta.fecha,
                                  ),
                            // En OSCURO: `paleta.texto` 0xFFEAF1F8 (texto
                            // principal del modo oscuro — el gris más claro
                            // en uso); en claro es no-op (remapeo solo dark).
                            style: AppTheme.estiloConPaleta(
                              context,
                              AppTheme.textoValorInformacion,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppTheme.espacioEntreDatos),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Mismo remapeo de paleta que la etiqueta Fecha.
                          Text(
                            textosActuales.rolMedico,
                            style: AppTheme.estiloConPaleta(
                              context,
                              AppTheme.textoEtiquetaInformacion,
                            ),
                          ),
                          Row(
                            children: [
                              AvatarPersona(
                                key: ValueKey(
                                  'avatar-medico-consulta-${consulta.id}',
                                ),
                                url: consulta.urlFotoMedico,
                                nombre: consulta.medico,
                                radio: AppTheme.radioAvatarListaChico,
                              ),
                              const SizedBox(width: AppTheme.espacioSm),
                              Expanded(
                                child: Text(
                                  consulta.medico,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  // Mismo remapeo que el valor de la fecha.
                                  style: AppTheme.estiloConPaleta(
                                    context,
                                    AppTheme.textoValorInformacion,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.espacioMd),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () {
                  final expandir = !_expandido;
                  if (expandir) widget.onExpandir?.call();
                  setState(() => _expandido = expandir);
                },
                icon: AnimatedRotation(
                  turns: _expandido ? 0.5 : 0.0,
                  duration: AppTheme.duracionChevronDetalle,
                  child: const Icon(Icons.expand_more),
                ),
                label: Text(_expandido ? textosActuales.pacOcultarDetalles : textosActuales.pacVerDetalles),
              ),
            ),
          ),
          if (_expandido)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppTheme.espacioMd,
                0,
                AppTheme.espacioMd,
                AppTheme.espacioMd,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: _contenidoDelDetalle(consulta),
              ),
            ),
        ],
      ),
    );
  }

  /// Hijos del tile (§5.4), EXCLUSIVO por estado del DETALLE del id:
  /// cargando → indicador chico SOLO (sin datos fantoche de debajo);
  /// error → mini-banner `peligro` con Reintentar (aislado); listo con
  /// campos → los ítems condicionales de siempre; listo SIN campos →
  /// vacío mini «Sin detalles clínicos registrados.» (el tile lo única
  /// que puede llegar acá es una consulta del listado HTTP enriquecida
  /// vacía, o una demo con campos — nunca tile sin chevron acá).
  List<Widget> _contenidoDelDetalle(ConsultaClinica consulta) {
    // En vuelo: SOLO el indicador (los campos del tile no van aún).
    if (widget.cargandoDetalle) {
      return [
        const Padding(
          padding: EdgeInsets.only(bottom: AppTheme.espacioMd),
          child: LinearProgressIndicator(),
        ),
      ];
    }
    if (widget.errorDetalle case final mensaje?) {
      return [_miniBannerError(mensaje)];
    }
    final campos = itemsDetallesClinicos(consulta);
    if (campos.isNotEmpty) return campos;
    // Vengo SIN nada: vacío mini del tile (§5.4 — caja estado vacío casa).
    return [
      Text(
        textosActuales.pacSinDetallesClinicos,
        textAlign: TextAlign.center,
        style: AppTheme.estiloConPaleta(
          context,
          AppTheme.textoEstadoVacioMovil,
        ),
      ),
    ];
  }

  /// Mini-banner de error DEL tile (estilo `_BannerError` de la pantalla,
  /// compacto): caja `peligroSuave` + texto `mensajeDeBackend` tal cual +
  /// «Reintentar» → [TarjetaConsultaHistoria.onReintentarDetalle].
  Widget _miniBannerError(String mensaje) {
    final esquema = Theme.of(context).colorScheme;
    return Container(
    padding: const EdgeInsets.all(AppTheme.espacioSm),
    decoration: BoxDecoration(
      color: esquema.errorContainer,
      borderRadius: BorderRadius.circular(AppTheme.radioCampo),
      border: Border.all(color: esquema.error),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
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
        const SizedBox(height: AppTheme.espacioXs),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: widget.onReintentarDetalle,
            icon: const Icon(Icons.refresh, size: AppTheme.iconoTamanoTab),
            label: Text(textosActuales.comunReintentar),
          ),
        ),
      ],
    ),
  );
  }
}
