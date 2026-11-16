import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/crear_reserva_repo.dart';
import '../../../../data/repositories/datos_demo_paciente.dart';
import '../../../../data/repositories/reserva_repo.dart';
import '../../../../domain/models/anuncio.dart';
import '../../../../routing/navegacion_movil.dart';
import '../../../../routing/ruta_app.dart';
import '../../../compartidas/novedades/novedades_view_model.dart';
import '../../../estilos/app_theme.dart';
import '../componentes/tarjeta_accion_movil.dart';
import '../componentes/tarjeta_consulta.dart';
import '../presentacion_reserva.dart';
import 'hoja_reservas.dart';
import 'inicio_paciente_movil_view_model.dart';

/// Tarjeta de consulta lista para las listas del portal (resumen y hoja):
/// el lugar/especialidad vienen de la presentación (`VistaReserva`) —
/// «Consultorio 3 · Orden MS-74921 · Número 7» igual que el mock.
TarjetaConsulta tarjetaConsultaDe({required VistaReserva vista}) =>
    TarjetaConsulta(
      key: ValueKey(vista.codigo),
      fecha: vista.reserva.fecha,
      especialidad: vista.especialidad,
      etiquetaEstado: 'Consulta agendada',
      lugar: vista.lugar,
    );

/// Estado vacío de consultas del mock (`.inicio-vacio`): caja centrada.
Widget estadoVacioConsultas() => Container(
  padding: const EdgeInsets.all(AppTheme.espacioLg),
  decoration: BoxDecoration(
    color: AppTheme.superficie,
    borderRadius: BorderRadius.circular(AppTheme.radio),
    border: Border.all(color: AppTheme.borde),
  ),
  alignment: Alignment.center,
  child: const Text(
    'Todavía no tenés consultas agendadas.',
    textAlign: TextAlign.center,
    style: AppTheme.textoEstadoVacioMovil,
  ),
);

/// Portal del paciente en móvil (F1): atajo principal, grid de 4 accesos,
/// "Tu próxima consulta" (resumen con la reserva más próxima) y "Novedades
/// de la institución" (las 2 más recientes). El encabezado (eyebrow +
/// saludo) vive en el shell (`ShellPacienteMovil`), como en el mockup.
///
/// Datos: repositorio por constructor — el shell SIEMPRE inyecta el repo
/// compartido (`crearReservaRepo`, fase de conexión §2.1); sin inyección
/// el fallback es la MISMA fábrica (`crearReservaRepo()`: HTTP por
/// defecto, `MEDISYNC_DEMO=true` el demo). [pacienteId] (RN-08) es el
/// usuario de la sesión real que el shell pasa por constructor; null →
/// identidad demo.
class InicioPacienteMovilView extends StatefulWidget {
  const InicioPacienteMovilView({
    super.key,
    this.repositorio,
    this.novedades,
    this.pacienteId,
    this.ahora,
  });

  /// Fuente de reservas del paciente; null → fábrica `crearReservaRepo()`
  /// (fallback, igual que el shell).
  final ReservaRepo? repositorio;

  /// Modelo compartido de novedades; null → solo semillas demo.
  final NovedadesViewModel? novedades;

  /// Paciente en sesión (RN-08); null → identidad demo (`pacienteDemoId`).
  final String? pacienteId;

  /// Reloj de la segmentación próximas/pasadas; null → `DateTime.now()`.
  /// Inyección para tests deterministas (mismo reloj fijo que el mock).
  final DateTime Function()? ahora;

  @override
  State<InicioPacienteMovilView> createState() =>
      _InicioPacienteMovilViewState();
}

/// Estado de la vista: `late final ReservaRepo _repositorio` y el VM del
/// portal. La hoja «Mis reservas» (RF-10, plan Móvil 5 §4.2) y el VM
/// REUSAN la MISMA instancia de `ReservaRepo`: la del shell en modo real
/// o el fallback de la fábrica (`crearReservaRepo`, F7). Nunca hay una
/// segunda instancia (una sola fuente de verdad para el repo compartido).
///
/// La vista es `RouteAware` con el [observadorRutasApp] (decisión (a) del
/// gap §2.7): al recobrar visibilidad tras un pop sobre el portal, llama
/// `cargar()` del VM para refrescar el snapshot de reservas (el portal
/// queda VIVO bajo el destino apilado por la fachada móvil; el page-diff
/// del shell reutiliza la página base sin volver a correr `initState`).
class _InicioPacienteMovilViewState extends State<InicioPacienteMovilView>
    with RouteAware {
  /// ÚNICA instancia del repo (plan Móvil 5 §4.2): `widget.repositorio` del
  /// shell; la fábrica como fallback en tests/uso aislado. La usan el VM del
  /// portal (cargando) y el call site de la hoja «Mis reservas».
  late final ReservaRepo _repositorio =
      widget.repositorio ?? crearReservaRepo();

  late final InicioPacienteMovilViewModel _modelo;

  /// ¿Ya nos suscribimos al [observadorRutasApp]? `didChangeDependencies`
  /// corre una vez por dependencia cambiada (y al menos una al montar): sin
  /// guardia re-suscribimos en cada movida — el RouteObserver reemplaza la
  /// suscripción, pero el costo es evitable.
  bool _suscriptoRutas = false;

  @override
  void initState() {
    super.initState();
    _modelo = InicioPacienteMovilViewModel(
      repositorio: _repositorio,
      novedades: widget.novedades,
      pacienteId: widget.pacienteId ?? pacienteDemoId,
      ahora: widget.ahora,
    );
    _modelo.addListener(_refrescar);
    _modelo.cargar();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_suscriptoRutas) return;
    // Sin modal route (uso fuera de Navigator, teórico) no hay a quién
    // observar: la vista queda sin recarga, igual que antes de RouteAware.
    // En routers de tests SIN observers el `ModalRoute` existe igual y la
    // suscripción al observador global no dispara nada: inofensiva.
    // (`PageRoute<void>` es lo que el RouteObserver strip discretamente:
    // `ModalRoute.of` devuelve el supertipo — el push del shell móvil,
    // páginas Material, SIEMPRE calza.)
    final ModalRoute<Object?>? ruta = ModalRoute.of(context);
    if (ruta is PageRoute<void>) {
      observadorRutasApp.subscribe(this, ruta);
      _suscriptoRutas = true;
    }
  }

  @override
  void didPopNext() {
    // Recarga el portal al recobrar visibilidad (fachada móvil): el portal
    // queda vivo bajo el destino apilado y su snapshot de reservas agota —
    // ver plan móvil 2 §2.7 (decisión (a) del gap M2-M4). `cargar()` es
    // idempotente: relee el historial del repo COMPARTIDO y notifica; la
    // Reserva nueva del wizard entra por la MISMA instancia.
    _modelo.cargar();
  }

  @override
  void dispose() {
    observadorRutasApp.unsubscribe(this);
    _modelo.removeListener(_refrescar);
    _modelo.dispose();
    super.dispose();
  }

  void _refrescar() => setState(() {});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        primary: false,
        // .msmov-content: padding 1rem y separación 1.25rem entre secciones.
        padding: const EdgeInsets.fromLTRB(
          AppTheme.espacioMd,
          AppTheme.espacioMd,
          AppTheme.espacioMd,
          AppTheme.espacioLg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('¿Qué necesitás hacer?', style: AppTheme.tituloSeccionMovil),
            const SizedBox(height: AppTheme.espacioEntreSeccionesMovil),
            // Atajo principal (M5.2): Reservar orden.
            TarjetaAccionMovil.principal(
              titulo: 'Reservar orden',
              descripcion: 'Agendá una consulta con uno de nuestros médicos',
              icono: Icons.calendar_month,
              // Fachada móvil: el atajo empuja el destino sobre el portal
              // (el back del wizard vuelve acá; tabs se recorren con la
              // barra inferior).
              onTap: () => abrirPantallaMovil(
                context,
                RutaApp.pacienteReservarOrden,
              ),
            ),
            const SizedBox(height: AppTheme.espacioEntreSeccionesMovil),
            _accesosGrid(),
            const SizedBox(height: AppTheme.espacioEntreSeccionesMovil),
            Text('Tu próxima consulta', style: AppTheme.tituloSeccionMovil),
            const SizedBox(height: AppTheme.espacioEntreSeccionesMovil),
            if (_modelo.proximaConsulta case final consulta?) ...[
              tarjetaConsultaDe(vista: consulta),
              const SizedBox(height: AppTheme.espacioMd),
            ] else
              estadoVacioConsultas(),
            const SizedBox(height: AppTheme.espacioEntreSeccionesMovil),
            Text(
              'Novedades de la institución',
              style: AppTheme.tituloSeccionMovil,
            ),
            const SizedBox(height: AppTheme.espacioEntreSeccionesMovil),
            for (final (i, novedad) in _modelo.novedadesRecientes.indexed)
              Padding(
                padding: EdgeInsets.only(
                  bottom: i < _modelo.novedadesRecientes.length - 1
                      ? AppTheme.espacioMd
                      : 0,
                ),
                child: _NovedadItem(novedad: novedad),
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: InkWell(
                // Fachada móvil (cota de pila; el link es consumible).
                onTap: () => abrirPantallaMovil(
                  context,
                  RutaApp.pacienteNovedades,
                ),
                borderRadius: BorderRadius.circular(AppTheme.radioCampo),
                child: const Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: AppTheme.espacioSm,
                    horizontal: AppTheme.espacioSm,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          'Ver todas las novedades',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.textoEnlacePrimarioMovil,
                        ),
                      ),
                      SizedBox(width: AppTheme.espacioXs),
                      Icon(
                        Icons.arrow_forward,
                        size: 16,
                        color: AppTheme.primario,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Grid de 2 columnas del mock (`.inicio-grid`): Mis reservas · Historia
  /// clínica · Novedades · Cerrar sesión. Dos columnas manuales (Expanded)
  /// para reemplazar la grilla sin riesgo de overflow en 320px.
  Widget _accesosGrid() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          children: [
            TarjetaAccionMovil(
              titulo: 'Mis reservas',
              icono: Icons.watch_later,
              // RF-10 (plan Móvil 5 §4.2): la hoja recibe el MISMO repo
              // compartido del portal + `pacienteId` (RN-08) + el contexto
              // de nombres ya cargado (`turnos`/`catalogo` del VM) — así
              // abrir la hoja sigue siendo GRATUITO (cero HTTP extra) y el
              // dropdown de la solapa «Pasadas» busca el catálogo vivo.
              onTap: () => mostrarHojaReservas(
                context,
                reservas: _modelo.reservasProximas,
                reservasPasadas: _modelo.reservasPasadas,
                repositorio: _repositorio,
                pacienteId: _modelo.pacienteId,
                contextoTurnos: _modelo.turnos,
                contextoCatalogo: _modelo.catalogo,
              ),
            ),
            const SizedBox(height: AppTheme.espacioAcceso),
            TarjetaAccionMovil(
              titulo: 'Novedades',
              icono: Icons.campaign,
              // Fachada móvil (cota de pila; el acceso es consumible).
              onTap: () => abrirPantallaMovil(
                context,
                RutaApp.pacienteNovedades,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(width: AppTheme.espacioAcceso),
      Expanded(
        child: Column(
          children: [
            TarjetaAccionMovil(
              titulo: 'Historia clínica',
              icono: Icons.assignment,
              // Fachada móvil (cota de pila; el acceso es consumible).
              onTap: () => abrirPantallaMovil(
                context,
                RutaApp.pacienteHistoriaClinica,
              ),
            ),
            const SizedBox(height: AppTheme.espacioAcceso),
            TarjetaAccionMovil(
              titulo: 'Cerrar sesión',
              icono: Icons.logout,
              // M3 (plan móvil 1): al login móvil propio. El CIERRE real
              // (limpiar `SesionActual`) llega con la fase de conexión
              // (plan 4): por eso el móvil llega con la sesión aún activa y
              // puede reloguear (el guard del portal no alcanza al login).
              onTap: () => context.goNamed(RutaApp.iniciarSesion.name),
            ),
          ],
        ),
      ),
    ],
  );
}

/// Ítem de novedad compacta del portal (`.inicio-novedad`, F1): fecha
/// "d de mes" + título. La categoría no existe en el modelo `Anuncio`
/// (desviación documentada del plan).
class _NovedadItem extends StatelessWidget {
  const _NovedadItem({required this.novedad});

  final Anuncio novedad;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.espacioMd,
        vertical: AppTheme.paddingAccesoVertical + 2,
      ),
      decoration: BoxDecoration(
        color: AppTheme.superficie,
        borderRadius: BorderRadius.circular(AppTheme.radio),
        border: Border.all(color: AppTheme.borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                TarjetaConsulta.formatearDiaMes(novedad.fechaPublicacion),
                style: AppTheme.textoFechaNovedadMovil,
              ),
            ],
          ),
          const SizedBox(height: AppTheme.espacioXs),
          Text(novedad.titulo, style: AppTheme.textoTituloNovedadMovil),
        ],
      ),
    );
  }
}
