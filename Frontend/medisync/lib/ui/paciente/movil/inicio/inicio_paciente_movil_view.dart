import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/datos_demo_paciente.dart';
import '../../../../data/repositories/reserva_repo.dart';
import '../../../../data/repositories/reserva_repo_mock.dart';
import '../../../../domain/models/anuncio.dart';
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
/// compartido (`crearReservaRepo`, fase de conexión §2.1); el mock queda
/// como fallback demo/tests. [pacienteId] (RN-08) es el usuario de la
/// sesión real que el shell pasa por constructor; null → identidad demo.
class InicioPacienteMovilView extends StatefulWidget {
  const InicioPacienteMovilView({
    super.key,
    this.repositorio,
    this.novedades,
    this.pacienteId,
    this.ahora,
  });

  /// Fuente de reservas del paciente; null → mock demo (fallback).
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

class _InicioPacienteMovilViewState extends State<InicioPacienteMovilView> {
  late final InicioPacienteMovilViewModel _modelo;

  @override
  void initState() {
    super.initState();
    _modelo = InicioPacienteMovilViewModel(
      // El shell inyecta el repo compartido (fase de conexión §2.1); el
      // fallback demo queda para tests/uso aislado de la vista.
      repositorio: widget.repositorio ?? ReservaRepoMock(),
      novedades: widget.novedades,
      pacienteId: widget.pacienteId ?? pacienteDemoId,
      ahora: widget.ahora,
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
              onTap: () => context.goNamed(RutaApp.pacienteReservarOrden.name),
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
                onTap: () => context.goNamed(RutaApp.pacienteNovedades.name),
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
              onTap: () => mostrarHojaReservas(
                context,
                reservas: _modelo.reservasProximas,
                reservasPasadas: _modelo.reservasPasadas,
              ),
            ),
            const SizedBox(height: AppTheme.espacioAcceso),
            TarjetaAccionMovil(
              titulo: 'Novedades',
              icono: Icons.campaign,
              onTap: () => context.goNamed(RutaApp.pacienteNovedades.name),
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
              onTap: () =>
                  context.goNamed(RutaApp.pacienteHistoriaClinica.name),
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
