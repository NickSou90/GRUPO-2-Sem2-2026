import 'package:flutter/material.dart';

import '../../../data/repositories/cuenta_repo.dart';
import '../../../data/repositories/notificaciones_repo.dart';
import '../../../data/services/sesion_actual.dart';
import '../../componentes/panel/campana_notificaciones.dart';
import '../../estilos/app_theme.dart';
import '../../../routing/ruta_app.dart';
import '../componentes/navbar_paciente.dart';
import 'componentes/barra_navegacion_inferior.dart';
import 'componentes/cabecera_movil.dart';
import 'componentes/menu_cuenta_movil.dart';

/// Shell del rol Paciente en móvil (`.msmov-frame`, F2): Scaffold con la
/// cabecera compacta arriba, el contenido de la ruta en el medio y la
/// barra de navegación inferior pegada abajo.
///
/// - Frame de teléfono: ancho máximo `AppTheme.anchoFrameMovil` centrado
///   sobre `AppTheme.fondo`; en pantallas ≥ `AppTheme.anchoUmbralFrameMovil`
///   insinúa el marco con borde lateral de 1px.
/// - `resizeToAvoidBottomInset` activo para no recortar contenido con el
///   teclado; respeta MediaQuery (notch y navegación gestual con SafeArea).
/// - [destinosTab] es la lista de pestañas de la barra (data-driven): las
///   rutas de paciente todavía no incluyen "Novedades" en `RutaApp`, así que
///   cada plan/ruteo la provee explícitamente.
/// - [destinoActual] permite marcar la pestaña activa por ruta directa
///   (útil cuando la ruta no mapea a `SeccionPaciente`); si no se pasa,
///   se usa `seccionActual.ruta`.
/// - [floatingActionButton] es el slot de acción flotante del Scaffold
///   (plan móvil 10, ETA 3): el FAB extendido «Crear nueva reserva» de la
///   pestaña Reservas llega armado por `seleccionarShellPaciente`
///   (`rutas_roles.dart`); el shell SOLO lo posiciona (zero lógica). Con
///   `null` (todas las demás pestañas y la web) no hay FAB.
class ShellPacienteMovil extends StatelessWidget {
  const ShellPacienteMovil({
    super.key,
    required this.child,
    required this.destinosTab,
    this.seccionActual = SeccionPaciente.inicio,
    this.destinoActual,
    this.eyebrow,
    this.titulo,
    this.saludo,
    this.subtitulo,
    this.floatingActionButton,
    this.sesion,
    this.onVerPerfil,
    this.onCerrarSesion,
    this.repositorioCuenta,
    this.repositorioNotificaciones,
  });

  /// Contenido de la ruta activa (el `child` del ShellRoute).
  final Widget child;

  /// Pestañas de la barra inferior (Inicio / Reservar / Historia / ...).
  final List<DestinoTabMovil> destinosTab;

  /// Sección actual del paciente (se reparte el mapeo a `RutaApp` de F7).
  final SeccionPaciente seccionActual;

  /// Ruta activa para la barra; prevalece sobre [seccionActual].
  final RutaApp? destinoActual;

  // Slots de la cabecera compacta.
  final String? eyebrow;
  final String? titulo;
  final String? saludo;
  final String? subtitulo;

  /// Acción flotante del `Scaffold` (slot puro: la arma el call site —
  /// ver doc de la clase); `null` ⇒ sin FAB.
  final Widget? floatingActionButton;

  /// Con sesión, la cabecera muestra el avatar del usuario (foto o
  /// iniciales); tocarlo abre el menú de la cuenta ([MenuCuentaMovil]):
  /// «Mi perfil» ([onVerPerfil]), «Cambiar contraseña» y «Cerrar sesión»
  /// ([onCerrarSesion]).
  final SesionActual? sesion;
  final VoidCallback? onVerPerfil;
  final VoidCallback? onCerrarSesion;

  /// Para tests: repo de «Cambiar contraseña» del menú de la cuenta.
  final CuentaRepo? repositorioCuenta;

  /// Para tests: repo de la campana de notificaciones de la cabecera; si
  /// no, la campana usa el HTTP con el JWT de [sesion].
  final NotificacionesRepo? repositorioNotificaciones;

  @override
  Widget build(BuildContext context) {
    final anchoPantalla = MediaQuery.sizeOf(context).width;
    final conBordes = anchoPantalla >= AppTheme.anchoUmbralFrameMovil;
    return Container(
      color: AppTheme.fondo,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: AppTheme.anchoFrameMovil),
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: conBordes
                  ? const Border(
                      left: BorderSide(
                        color: AppTheme.borde,
                        width: AppTheme.grosorBordeFrame,
                      ),
                      right: BorderSide(
                        color: AppTheme.borde,
                        width: AppTheme.grosorBordeFrame,
                      ),
                    )
                  : null,
            ),
            // El borde lateral consume el espacio (como en CSS), el
            // Scaffold queda dentro de los 1px de cada lado.
            child: Padding(
              padding: conBordes
                  ? const EdgeInsets.symmetric(
                      horizontal: AppTheme.grosorBordeFrame,
                    )
                  : EdgeInsets.zero,
              child: Scaffold(
                backgroundColor: AppTheme.fondo,
                resizeToAvoidBottomInset: true,
                floatingActionButton: floatingActionButton,
                body: Column(
                  children: [
                    SafeArea(
                      bottom: false,
                      child: CabeceraMovil(
                        eyebrow: eyebrow,
                        titulo: titulo,
                        saludo: saludo,
                        subtitulo: subtitulo,
                        accion: sesion == null
                            ? null
                            : Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Misma campana que la barra web.
                                  CampanaNotificaciones(
                                    sesion: sesion,
                                    repositorio: repositorioNotificaciones,
                                  ),
                                  const SizedBox(width: AppTheme.espacioXs),
                                  MenuCuentaMovil(
                                    sesion: sesion,
                                    onVerPerfil: onVerPerfil,
                                    onCerrarSesion: onCerrarSesion,
                                    repositorioCuenta: repositorioCuenta,
                                  ),
                                ],
                              ),
                      ),
                    ),
                    Expanded(child: SafeArea(top: false, child: child)),
                  ],
                ),
                bottomNavigationBar: BarraNavegacionInferior(
                  destinos: destinosTab,
                  destinoActual: destinoActual ?? seccionActual.ruta,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
