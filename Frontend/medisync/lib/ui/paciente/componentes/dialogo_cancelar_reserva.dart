import 'package:flutter/material.dart';

import '../../../../data/services/api_error.dart';
import '../../componentes/banner_mensaje.dart';
import '../../componentes/boton_principal.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import '../../../l10n/idioma_app.dart';

/// Confirmación de cancelación (RF-09). Diálogo auto-gestionado:
/// muestra la fila (título «Cancelar reserva», detalle [tituloDetalle]),
/// botón «Volver» (secundario, cierra sin nada) y «Confirmar cancelación»
/// (primario, `BotonPrincipal` con cargando mientras vuela [onConfirmar]).
/// CONTRATO DE CALLBACK: [onConfirmar] hace el DELETE y PROPAGA `ApiError`
/// (no se atrapa adentro): si lanza → banner interno `BannerMensaje(error)`
/// con `error.mensajeDeBackend` y el diálogo QUEDA ABIERTO; si NO lanza →
/// cierra con `Navigator.pop(context, true)` y el HOST muestra el banner
/// de éxito («La reserva fue cancelada.») y refresca su listado.
class DialogoCancelarReserva extends StatefulWidget {
  const DialogoCancelarReserva({
    super.key,
    required this.tituloDetalle,
    required this.onConfirmar,
  });

  /// Detalle es-UY de la fila (fecha larga del heading de la tarjeta).
  final String tituloDetalle;

  /// El DELETE (VM → repo). Propaga `ApiError` — el banner interno del
  /// diálogo muestra `mensajeDeBackend` tal cual (RNF-09).
  final Future<void> Function() onConfirmar;

  /// Abre el diálogo (molde F9: `showDialog` + `Tarjeta` + banner interno).
  /// Resuelve `true` SOLO cuando la cancelación salió (204 del backend).
  static Future<void> mostrar(
    BuildContext context, {
    required String tituloDetalle,
    required Future<void> Function() onConfirmar,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (contexto) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(AppTheme.espacioMd),
        constraints: const BoxConstraints(maxWidth: AppTheme.anchoFormulario),
        child: SingleChildScrollView(
          child: DialogoCancelarReserva(
            key: const ValueKey('reservas-dialogo-cancelar'),
            tituloDetalle: tituloDetalle,
            onConfirmar: onConfirmar,
          ),
        ),
      ),
    );
  }

  @override
  State<DialogoCancelarReserva> createState() => _DialogoCancelarReservaState();
}

class _DialogoCancelarReservaState extends State<DialogoCancelarReserva> {
  bool _cargando = false;
  String? _error;

  /// Confirma la cancelación: el DELETE vuela con spinner ([cargando]);
  /// `ApiError` → banner interno con `mensajeDeBackend` tal cual (RNF-09)
  /// y el diálogo QUEDA ABIERTO (el backend es la verdad del 409/404);
  /// éxito → `pop(true)` y el HOST pinta el banner de éxito + refresco.
  Future<void> _confirmar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      await widget.onConfirmar();
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiError catch (error) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _error = error.mensajeDeBackend;
      });
    }
  }

  void _volver() => Navigator.of(context).pop();

  @override
  Widget build(BuildContext context) {
    final temas = Theme.of(context).textTheme;

    return Tarjeta(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(textosActuales.pacCancelarReserva, style: temas.titleLarge),
          const SizedBox(height: AppTheme.espacioSm),
          Text(widget.tituloDetalle, style: temas.bodyMedium),
          if (_error != null) ...[
            const SizedBox(height: AppTheme.espacioMd),
            BannerMensaje(tipo: TipoBanner.error, texto: _error!),
          ],
          const SizedBox(height: AppTheme.espacioLg),
          const Divider(),
          const SizedBox(height: AppTheme.espacioSm),
          // Pie de acciones (molde F9): en <420px apilan solas con `Wrap`
          // — nunca desbordan a 320px.
          Wrap(
            alignment: WrapAlignment.end,
            spacing: AppTheme.espacioMd,
            runSpacing: AppTheme.espacioSm,
            children: [
              OutlinedButton(
                key: const ValueKey('reservas-dialogo-volver'),
                onPressed: _cargando ? null : _volver,
                child: Text(textosActuales.comunVolver),
              ),
              BotonPrincipal(
                key: const ValueKey('reservas-dialogo-confirmar'),
                texto: textosActuales.pacConfirmarCancelacion,
                cargando: _cargando,
                onPressed: _cargando ? null : _confirmar,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Diálogo de MOTIVO (botón gris presionado): título «No se puede
/// cancelar», el motivo de la copia congelada y un único botón «Entendido».
class DialogoMotivoNoCancelable {
  const DialogoMotivoNoCancelable._();

  /// Abre el diálogo de motivo (mismo molde F9, sin estado: nada vuela).
  static Future<void> mostrar(
    BuildContext context, {
    required String motivo,
  }) {
    return showDialog<void>(
      context: context,
      builder: (contexto) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(AppTheme.espacioMd),
        constraints: const BoxConstraints(maxWidth: AppTheme.anchoFormulario),
        child: SingleChildScrollView(
          child: Tarjeta(
            key: const ValueKey('reservas-dialogo-motivo'),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  textosActuales.pacNoSePuedeCancelar,
                  style: Theme.of(contexto).textTheme.titleLarge,
                ),
                const SizedBox(height: AppTheme.espacioSm),
                Text(
                  motivo,
                  style: Theme.of(contexto).textTheme.bodyMedium,
                ),
                const SizedBox(height: AppTheme.espacioLg),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: AppTheme.espacioMd,
                  runSpacing: AppTheme.espacioSm,
                  children: [
                    BotonPrincipal(
                      texto: textosActuales.comunEntendido,
                      onPressed: () => Navigator.of(contexto).pop(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
