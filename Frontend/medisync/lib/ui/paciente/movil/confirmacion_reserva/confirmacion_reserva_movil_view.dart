import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../domain/models/reserva.dart';
import '../../../../routing/ruta_app.dart';
// BannerMensaje vive en ui/componentes (componentes del app, plan web).
import '../../../componentes/banner_mensaje.dart';
// TarjetaInformacion/ItemInformacion viven en componentes del móvil (plan 0).
import '../componentes/tarjeta_informacion.dart';
import '../../../estilos/app_theme.dart';
import '../presentacion_reserva.dart';
import '../reservar_orden/componentes/fechas_es.dart';
import '../reservar_orden/textos_reserva_orden.dart';
import '../../reservar_orden/reservar_orden_view_model.dart';
import 'componentes/tarjeta_datos.dart';
import '../../../../l10n/idioma_app.dart';

/// Pantalla «¡Reserva Confirmada!» del mockup móvil (`Paciente/movil/
/// Confirmacion_Reserva`, plan móvil 2 §2.5/M4): check verde de 72px, badge
/// con el código de la reserva, «Datos del Paciente», «Detalles de la
/// Reserva» (estado Confirmada, consultorio y número de atención), la nota
/// de ventanilla (15 min) y las acciones «Nueva Reserva» / «Ir al Inicio».
///
/// Alimentada por el paquete `DatosConfirmacionReserva` de la WEB (M1.4 del
/// plan Móvil 4) que NAVEGA CON LOS DATOS (extra de go_router, patrón
/// congelado del brief web CU 2.2): NO releé del repo. El guard de la ruta
/// (rutas_roles.dart) redirige al wizard si llega sin datos. La pestaña
/// activa de la barra es «Reservas» (desde la ETA 2 del plan móvil 10 el
/// shell mapea esta ruta a la pestaña del listado, §4.2).
///
/// Ticket M1.2 armado desde la `Reserva` + contexto del wizard (turno →
/// médico/especialidad/consultorio vía los nombres del paquete; con catálogo
/// sin nombre cae a «Médico `#<id>`» / «Consultorio N», como la web): código
/// `MS-<id>` (presentación, checklist E2E), estado vía
/// `EstadoReserva.etiqueta`, y Datos del Paciente del repo (sin datos el
/// bloque se oculta, como en la web).
class ConfirmacionReservaMovilView extends StatelessWidget {
  const ConfirmacionReservaMovilView({super.key, required this.datos});

  /// Paquete de confirmación creado por el wizard (navega con los datos).
  final DatosConfirmacionReserva datos;

  /// Código de presentación del ticket (`MS-<id>`).
  String get _codigo => VistaReserva(datos.reserva).codigo;

  /// Fecha+hora de la franja elegida: la `Reserva` del 201 viaja con la
  /// fecha (medianoche) y la hora queda en el paquete del wizard
  /// (`horaInicioTurno`, 'HH:mm') — mismo armado que la web.
  DateTime get _fechaHora {
    final partes = datos.horaInicioTurno.split(':');
    return DateTime(
      datos.reserva.fecha.year,
      datos.reserva.fecha.month,
      datos.reserva.fecha.day,
      int.tryParse(partes.first) ?? 0,
      partes.length > 1 ? (int.tryParse(partes[1]) ?? 0) : 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    final estado = datos.reserva.estado;
    final esquema = Theme.of(context).colorScheme;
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
          _encabezado(esquema),
          const SizedBox(height: AppTheme.espacioEntreSeccionesMovil),
          // Sin datos del paciente el bloque se oculta (como la web): tres
          // «Sin dato» parecían un error de la reserva.
          if (datos.datosPaciente case final paciente?) ...[
            _tarjetaDatosPaciente(paciente),
            const SizedBox(height: AppTheme.espacioEntreSeccionesMovil),
          ],
          _tarjetaDetalles(estado),
          const SizedBox(height: AppTheme.espacioEntreSeccionesMovil),
          BannerMensaje(
            tipo: TipoBanner.informacion,
            texto: TextosReservaOrden.notaVentanilla(_codigo),
          ),
          const SizedBox(height: AppTheme.espacioEntreSeccionesMovil),
          // Resets de la confirmación: SIEMPRE goNamed (navegación
          // imperativa queda afuera del detalle del wiring, acá no se
          // consulta la cota). Son los que normalizan el stack del shell
          // tras el apilar:true del wizard→confirmación (plan §2, regla 2).
          //
          // «Nueva Reserva» (plan móvil 10, ETA 4): el wizard YA NO es
          // pestaña, así que un `goNamed(pacienteReservarOrden)` a secas
          // dejaría la pila `[Wizard]` SIN Inicio ⇒ el back de Android
          // cerraría la app. Se reproduce el patrón «reset + apilar» de la
          // fachada F1 (el mismo de `irATabMovilEn`, que es dos llamadas:
          // no existe helper aparte): `goNamed(paciente)` +
          // `pushNamed(pacienteReservarOrden)` ⇒ pila `[Inicio, Wizard]`,
          // FRESCA (nueva selección en cero) y normalizada (back → Inicio).
          OutlinedButton.icon(
            onPressed: () {
              context.goNamed(RutaApp.paciente.name);
              context.pushNamed(RutaApp.pacienteReservarOrden.name);
            },
            icon: const Icon(Icons.add_circle_outline, size: 20),
            label: Text(textosActuales.pacNuevaReserva),
          ),
          const SizedBox(height: AppTheme.espacioSm),
          FilledButton.icon(
            onPressed: () => context.goNamed(RutaApp.paciente.name),
            icon: const Icon(Icons.home, size: 20),
            label: Text(textosActuales.comunIrAlInicio),
          ),
        ],
      ),
    );
  }

  /// Bloque «Datos del Paciente»: del repo (demo trae el triplete; con
  /// HTTP sale del perfil del paciente autenticado).
  Widget _tarjetaDatosPaciente(DatosPacienteReserva paciente) {
    return TarjetaDatosMovil(
      icono: Icons.person,
      titulo: TextosReservaOrden.tituloDatosPaciente,
      items: [
        ItemInformacion(TextosReservaOrden.campoNombreCompleto, paciente.nombre),
        ItemInformacion(TextosReservaOrden.campoCedula, paciente.cedula),
        ItemInformacion(TextosReservaOrden.campoEmail, paciente.correo),
      ],
    );
  }

  /// Bloque «Detalles de la Reserva» con el badge del estado. Los nombres
  /// vienen del CONTEXTO del wizard (turno de la cascada).
  Widget _tarjetaDetalles(EstadoReserva estado) {
    return TarjetaDatosMovil(
      icono: Icons.calendar_month,
      titulo: TextosReservaOrden.tituloDetallesReserva,
      items: [
        ItemInformacion(
          TextosReservaOrden.campoEspecialidad,
          datos.nombreEspecialidad ?? textosActuales.pacEspecialidadNumero(datos.reserva.especialidadId ?? '?'),
        ),
        ItemInformacion(
          TextosReservaOrden.campoMedico,
          datos.nombreMedico ??
              textosActuales.pacMedicoNumero(datos.reserva.medicoId ?? '?'),
        ),
        // Valor resaltado (text-primary del mockup).
        ItemInformacion(
          TextosReservaOrden.campoDiaHora,
          diaYHora(_fechaHora),
        ),
        ItemInformacion(
          TextosReservaOrden.campoConsultorio,
          datos.nombreConsultorio ?? textosActuales.pacConsultorioDesconocido,
        ),
        ItemInformacion(
          TextosReservaOrden.campoNumeroAtencion,
          datos.reserva.numeroEnTurno.toString(),
        ),
      ],
      // Badge del estado: etiqueta es-UY del contrato (RESERVADO →
      // «Confirmada», como el estado de la demo/reserva nueva).
      badgeEtiqueta: TextosReservaOrden.campoEstado,
      badgeTexto: estado.etiqueta,
    );
  }

  /// Encabezado del mockup: check en círculo verde de 72px, título,
  /// subtítulo y badge del código con el ticket (formato demo `MS-<id>`).
  Widget _encabezado(ColorScheme esquema) => Column(
    children: [
      Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          color: esquema.tertiaryContainer,
          shape: BoxShape.circle,
          border: Border.fromBorderSide(
            BorderSide(color: esquema.tertiary, width: 2),
          ),
        ),
        alignment: Alignment.center,
        child: Semantics(
          label: TextosReservaOrden.semanticsReservaConfirmada,
          child: Icon(
            Icons.check,
            size: 38,
            color: esquema.onTertiaryContainer,
          ),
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
      _badgeCodigo(esquema),
    ],
  );

  /// Badge de código (badge-codigo del mockup) centrado, sin desbords.
  Widget _badgeCodigo(ColorScheme esquema) => Center(
    child: Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.espacioMd,
        vertical: AppTheme.espacioSm + 2,
      ),
      decoration: BoxDecoration(
        color: esquema.tertiaryContainer,
        borderRadius: BorderRadius.circular(AppTheme.radioInsignia),
        border: Border.all(color: esquema.tertiary),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.local_activity,
            size: 18,
            color: esquema.onTertiaryContainer,
          ),
          const SizedBox(width: AppTheme.espacioXs + 2),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${TextosReservaOrden.prefijoCodigo}$_codigo',
                style: AppTheme.textoInsigniaConsulta,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
