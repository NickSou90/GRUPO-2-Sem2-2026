import 'package:flutter/material.dart';

import '../../../domain/models/filtro_historial.dart';
import '../../estilos/app_theme.dart';
import '../../../l10n/idioma_app.dart';

/// Control de ORDEN del listado de reservas (pestaña «Reservas», web y
/// móvil): pills segmentadas para el CRITERIO («Creadas recientemente» /
/// «Por fecha») + un botón que alterna la DIRECCIÓN (ascendente /
/// descendente) del criterio activo.
///
/// Widget puro: el estado vive en el VM de cada plataforma, que pasa el
/// [criterio] y la [direccion] vigentes y recibe los cambios por
/// [onCriterio] / [onDireccion]. Tokens SOLO de `AppTheme`; las etiquetas
/// se achican con `FittedBox` para no desbordar a 320px (AGENTS regla 5).
class SelectorOrdenReservas extends StatelessWidget {
  const SelectorOrdenReservas({
    super.key,
    required this.criterio,
    required this.direccion,
    required this.onCriterio,
    required this.onDireccion,
  });

  /// Criterio activo (la pill resaltada).
  final CriterioOrdenReservas criterio;

  /// Dirección activa (el ícono del botón).
  final OrdenHistorial direccion;

  /// Tap en una pill de criterio.
  final ValueChanged<CriterioOrdenReservas> onCriterio;

  /// Tap en el botón de dirección: recibe la dirección NUEVA (la inversa).
  final ValueChanged<OrdenHistorial> onDireccion;

  // — Claves de verificación (widget tests) —
  /// Pill «Creadas recientemente».
  static const claveCreadas = Key('orden-reservas-creadas');

  /// Pill «Por fecha».
  static const claveFecha = Key('orden-reservas-fecha');

  /// Botón que alterna ascendente / descendente.
  static const claveDireccion = Key('orden-reservas-direccion');

  /// Texto de la pill de orden por creación.
  static String get textoCreadas => textosActuales.pacOrdenCreadas;

  /// Texto de la pill de orden por fecha de la consulta.
  static String get textoFecha => textosActuales.pacOrdenPorFecha;

  /// Tooltip / etiqueta accesible del botón según la dirección vigente.
  static String textoDireccion(OrdenHistorial direccion) =>
      direccion == OrdenHistorial.ascendente
      ? textosActuales.pacOrdenAscendente
      : textosActuales.pacOrdenDescendente;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: _pills(context)),
        const SizedBox(width: AppTheme.espacioXs),
        _botonDireccion(context),
      ],
    );
  }

  Widget _pills(BuildContext context) {
    Widget pildora(String etiqueta, CriterioOrdenReservas valor, Key clave) {
      final activa = criterio == valor;
      return Expanded(
        child: Semantics(
          button: true,
          selected: activa,
          child: InkWell(
            key: clave,
            onTap: () => onCriterio(valor),
            borderRadius: BorderRadius.circular(AppTheme.radioCampo),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              constraints: const BoxConstraints(
                minHeight: AppTheme.altoTapMinimo,
              ),
              padding: AppTheme.paddingPillReserva,
              decoration: BoxDecoration(
                color: activa ? AppTheme.paleta(context).superficie : Colors.transparent,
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
                      ? AppTheme.estiloConPaleta(
                          context,
                          AppTheme.textoPestanaActiva,
                        )
                      : AppTheme.textoPestanaInactiva,
                ),
              ),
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
          pildora(textoCreadas, CriterioOrdenReservas.creacion, claveCreadas),
          pildora(textoFecha, CriterioOrdenReservas.fecha, claveFecha),
        ],
      ),
    );
  }

  Widget _botonDireccion(BuildContext context) {
    final ascendente = direccion == OrdenHistorial.ascendente;
    final texto = textoDireccion(direccion);
    return Tooltip(
      message: texto,
      child: Semantics(
        button: true,
        label: texto,
        excludeSemantics: true,
        child: OutlinedButton(
          key: claveDireccion,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.paleta(context).primario,
            side:  BorderSide(color: AppTheme.paleta(context).borde),
            backgroundColor: AppTheme.paleta(context).fondoControl,
            minimumSize: const Size.square(AppTheme.altoTapMinimo),
            padding: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radioCampo),
            ),
          ),
          onPressed: () => onDireccion(
            ascendente ? OrdenHistorial.descendente : OrdenHistorial.ascendente,
          ),
          child: Icon(
            ascendente ? Icons.arrow_upward : Icons.arrow_downward,
            size: AppTheme.iconoTamanoTab,
          ),
        ),
      ),
    );
  }
}
