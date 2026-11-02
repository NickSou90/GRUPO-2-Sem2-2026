import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/datos_demo_paciente.dart';
import '../../../../domain/models/reserva_paciente.dart';
import '../../../../routing/ruta_app.dart';
// BannerMensaje vive en ui/componentes (componentes del app, plan web).
import '../../../componentes/banner_mensaje.dart';
// TarjetaInformacion/ItemInformacion viven en componentes del móvil (plan 0).
import '../componentes/tarjeta_informacion.dart';
import '../../../estilos/app_theme.dart';
import '../reservar_orden/componentes/fechas_es.dart';
import '../reservar_orden/textos_reserva_orden.dart';
import 'componentes/tarjeta_datos.dart';

/// Pantalla «¡Reserva Confirmada!» del mockup móvil (`Paciente/movil/
/// Confirmacion_Reserva`, plan móvil 2 §2.5/M4): check verde de 72px, badge
/// con el código de la reserva, «Datos del Paciente», «Detalles de la
/// Reserva» (estado Confirmada, consultorio y número de atención), la nota
/// de ventanilla (30 min) y las acciones «Nueva Reserva» / «Ir al Inicio».
///
/// Alimentada por la reserva que NAVEGA CON LOS DATOS (extra de go_router,
/// patrón congelado del brief web CU 2.2): NO releé del repo. El guard de la
/// ruta (rutas_roles.dart) redirige al wizard si llega sin datos. La
/// pestaña activa de la barra es «Reservar» (el shell mapea esta ruta a la
/// sección de reservar, §4.2).
///
/// Datos del paciente: la `ReservaPaciente` no viaja con cédula/correo; la
/// fuente del nombre es la sesión demo centralizada del plan 0
/// (`datos_demo_paciente.dart`, sin hardcodear en la vista) y lo que la
/// sesión real (CU 1.1) provea llega por el mismo centralizado. Lo que falta
/// muestra «Sin dato», como el mockup.
class ConfirmacionReservaMovilView extends StatelessWidget {
  const ConfirmacionReservaMovilView({super.key, required this.reserva});

  /// Reserva creada por el wizard (navega con los datos).
  final ReservaPaciente reserva;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      primary: false,
      // .msmov-content: padding 1rem con base extendida abajo.
      padding: const EdgeInsets.fromLTRB(
        AppTheme.espacioMd,
        AppTheme.espacioMd,
        AppTheme.espacioMd,
        AppTheme.espacioLg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _encabezado(),
          const SizedBox(height: AppTheme.espacioEntreSeccionesMovil),
          TarjetaDatosMovil(
            icono: Icons.person,
            titulo: TextosReservaOrden.tituloDatosPaciente,
            items: [
              ItemInformacion(
                TextosReservaOrden.campoNombreCompleto,
                pacienteDemoNombre,
              ),
              ItemInformacion(
                TextosReservaOrden.campoCedula,
                TextosReservaOrden.datoAusente,
              ),
              ItemInformacion(
                TextosReservaOrden.campoEmail,
                TextosReservaOrden.datoAusente,
              ),
            ],
          ),
          const SizedBox(height: AppTheme.espacioEntreSeccionesMovil),
          TarjetaDatosMovil(
            icono: Icons.calendar_month,
            titulo: TextosReservaOrden.tituloDetallesReserva,
            items: [
              ItemInformacion(
                TextosReservaOrden.campoEspecialidad,
                reserva.especialidad,
              ),
              ItemInformacion(TextosReservaOrden.campoMedico, reserva.medico),
              // Valor resaltado (text-primary del mockup).
              ItemInformacion(
                TextosReservaOrden.campoDiaHora,
                diaYHora(reserva.fecha),
              ),
              ItemInformacion(
                TextosReservaOrden.campoConsultorio,
                reserva.consultorio,
              ),
              ItemInformacion(
                TextosReservaOrden.campoNumeroAtencion,
                reserva.numero.toString(),
              ),
            ],
            badgeEtiqueta: TextosReservaOrden.campoEstado,
            badgeTexto: TextosReservaOrden.estadoConfirmada,
          ),
          const SizedBox(height: AppTheme.espacioEntreSeccionesMovil),
          // Nota informativa del mockup (alert-info): ventanilla 30 min.
          BannerMensaje(
            tipo: TipoBanner.informacion,
            texto: TextosReservaOrden.notaVentanilla(reserva.id),
          ),
          const SizedBox(height: AppTheme.espacioEntreSeccionesMovil),
          OutlinedButton.icon(
            onPressed: () =>
                context.goNamed(RutaApp.pacienteReservarOrden.name),
            icon: const Icon(Icons.add_circle_outline, size: 20),
            label: const Text('Nueva Reserva'),
          ),
          const SizedBox(height: AppTheme.espacioSm),
          FilledButton.icon(
            onPressed: () => context.goNamed(RutaApp.paciente.name),
            icon: const Icon(Icons.home, size: 20),
            label: const Text('Ir al Inicio'),
          ),
        ],
      ),
    );
  }

  /// Encabezado del mockup: check en círculo verde de 72px, título,
  /// subtítulo y badge del código con el ticket (`#` + id, como `script.js`).
  Widget _encabezado() => Column(
    children: [
      Container(
        width: 72,
        height: 72,
        decoration: const BoxDecoration(
          color: AppTheme.exitoSuaveConfirmacion,
          shape: BoxShape.circle,
          border: Border.fromBorderSide(
            BorderSide(color: AppTheme.exito, width: 2),
          ),
        ),
        alignment: Alignment.center,
        child: Semantics(
          label: TextosReservaOrden.semanticsReservaConfirmada,
          child: const Icon(Icons.check, size: 38, color: AppTheme.exito),
        ),
      ),
      const SizedBox(height: AppTheme.espacioSm),
      Text(
        TextosReservaOrden.confirmacionTitulo,
        style: AppTheme.tituloConfirmacionMovil,
      ),
      const SizedBox(height: AppTheme.espacioXs),
      Text(
        TextosReservaOrden.confirmacionSubtitulo,
        textAlign: TextAlign.center,
        style: AppTheme.subtituloCabeceraMovil,
      ),
      const SizedBox(height: AppTheme.espacioMd),
      _badgeCodigo(),
    ],
  );

  /// Badge de código (badge-codigo del mockup) centrado, sin desbords.
  Widget _badgeCodigo() => Center(
    child: Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.espacioMd,
        vertical: AppTheme.espacioSm + 2,
      ),
      decoration: BoxDecoration(
        color: AppTheme.exitoSuaveConfirmacion,
        borderRadius: BorderRadius.circular(AppTheme.radioInsignia),
        border: Border.all(color: AppTheme.exito),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.local_activity, size: 18, color: AppTheme.exito),
          const SizedBox(width: AppTheme.espacioXs + 2),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${TextosReservaOrden.prefijoCodigo}${reserva.id}',
                style: AppTheme.textoInsigniaConsulta,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
