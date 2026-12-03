import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../data/repositories/datos_demo_paciente.dart';
import '../../../../data/repositories/pase_repo.dart';
import '../../../../data/repositories/reserva_repo.dart';
import '../../../../data/services/api_client.dart';
import '../../../../data/services/sesion_actual.dart';
import '../../../../domain/models/disponibilidad.dart';
import '../../../../domain/models/pase_paciente.dart';
import '../../../../routing/navegacion_movil.dart';
import '../../../../routing/ruta_app.dart';
import '../../../componentes/banner_mensaje.dart';
import '../../../componentes/mostrar_al_aparecer.dart';
import '../../../estilos/app_theme.dart';
import '../../componentes/aviso_pase_reserva.dart';
import '../../pases/mis_pases_view_model.dart';
import '../../reservar_orden/componentes/calendario_disponibilidad.dart';
import '../../reservar_orden/reservar_orden_view_model.dart';
import '../presentacion_reserva.dart';
import 'componentes/panel_horarios_dia_movil.dart';
import 'componentes/selector_especialidad_movil.dart';
import 'componentes/tarjeta_medico_movil.dart';
import 'componentes/resumen_seleccion_movil.dart';
import 'componentes/fechas_es.dart';
import 'reservar_orden_movil_view_model.dart';
import 'textos_reserva_orden.dart';
import '../../../../l10n/idioma_app.dart';

/// Wizard «Reservar Orden» móvil (plan móvil 2 §2, M2/M3 — mockup
/// `Paciente/movil/Reservar_Orden`): dropdown de especialidad, tarjetas de
/// médico ordenadas por su próximo disponible (check en la seleccionada),
/// calendario de disponibilidad (verde / rojo completo / gris) y, al elegir
/// un día, sus chips de hora agrupados por consultorio, resumen
/// de la elección y botón «Confirmar Reserva» protegido contra doble envío.
///
/// - Estado: `ReservarOrdenMovilViewModel` (ChangeNotifier) cargado en
///   initState con el repo que inyecta el shell (fase de conexión §2.1:
///   `crearReservaRepo`, compartido con el portal); el mock queda como
///   fallback demo/tests. [pacienteId] (RN-08) viaja del shell con el
///   usuario de la sesión; en HTTP el backend lo ignora (resuelve por
///   token) y el parámetro solo alimenta al demo/mock.
/// - Encabezado del mock («Reservar Orden» + «Seleccioná tu consulta
///   médica»): lo pinta el `ShellPacienteMovil` cuando la ruta del M4 lo
///   muestre (pestaña «Reservar» activa); la vista tiene solo el flujo.
/// - Confirmación: mientras no exista la pantalla del M4, [alConfirmar] es
///   el gancho del anfitrión y en navegación real llevará la reserva creada
///   a la confirmación. Con `alConfirmar` null, la vista muestra por ahora
///   el banner de éxito (recorrida del M5: ya lo reemplaza la pantalla M4).
class ReservarOrdenMovilView extends StatefulWidget {
  const ReservarOrdenMovilView({
    super.key,
    this.repositorio,
    this.pacienteId,
    this.alConfirmar,
    this.alCrearReserva,
    this.repositorioPases,
  });

  /// Repo de la cascada (M1.4); null → mock demo (fallback).
  final ReservaRepo? repositorio;

  /// Pases del paciente para el aviso de pase de la especialidad elegida;
  /// el shell pasa el suyo. null → HTTP sin sesión: el aviso queda en
  /// «requiere pase» sin afirmar si lo tiene.
  final PasesPacienteRepo? repositorioPases;

  /// Paciente en sesión (RN-08); null → identidad demo (`pacienteDemoId`).
  final String? pacienteId;

  /// Llegante del paquete de confirmación (M4 navega con él); null →
  /// banner de éxito temporal de la vista.
  final void Function(DatosConfirmacionReserva datos)? alConfirmar;

  /// Actualiza los datos del paciente tras crear una reserva.
  final Future<void> Function()? alCrearReserva;

  @override
  State<ReservarOrdenMovilView> createState() => _ReservarOrdenMovilViewState();
}

class _ReservarOrdenMovilViewState extends State<ReservarOrdenMovilView> {
  late final ReservarOrdenMovilViewModel _modelo;
  DatosConfirmacionReserva? _reservaExitosa;

  /// Ancla de los horarios del día: al tocar un día la pantalla baja hasta acá.
  final _claveHorariosDia = GlobalKey();

  @override
  void initState() {
    super.initState();
    _modelo = ReservarOrdenMovilViewModel(
      repositorio: widget.repositorio,
      pacienteId: widget.pacienteId ?? pacienteDemoId,
    );
    _modelo.addListener(_refrescar);
    _modelo.cargar();
    _pases.addListener(_refrescar);
    _pases.cargar();
  }

  /// Pases del paciente (aviso de pase de la especialidad elegida).
  late final MisPasesViewModel _pases = MisPasesViewModel(
    widget.repositorioPases ??
        PasesPacienteRepoHttp(
          ApiClient(tokenProvider: TokenProviderSesion(SesionActual())),
        ),
  );

  /// Aviso de pase de la especialidad elegida, para el día elegido (o hoy).
  AvisoPase? get _avisoPase {
    final elegida = _modelo.especialidadElegida;
    if (elegida == null) return null;
    return evaluarPaseParaReserva(
      requierePase: elegida.requierePase,
      especialidadId: elegida.id,
      pases: _pases.pases,
      fecha: _modelo.diaElegido ?? DateTime.now(),
    );
  }

  @override
  void dispose() {
    _modelo.removeListener(_refrescar);
    _modelo.dispose();
    _pases.removeListener(_refrescar);
    _pases.dispose();
    super.dispose();
  }

  void _refrescar() => setState(() {});

  void _elegirDia(DiaDisponible dia) {
    _modelo.elegirDia(dia.fecha);
    // Tras el rebuild el panel ya existe: la pantalla baja hasta dejarlo
    // arriba (o hasta el final si no hay más contenido debajo).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final contexto = _claveHorariosDia.currentContext;
      if (contexto == null || !contexto.mounted) return;
      unawaited(
        Scrollable.ensureVisible(
          contexto,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
        ),
      );
    });
  }

  Future<void> _confirmar() async {
    // Fix review F5: el banner de éxito del fallback no puede convivir con
    // el banner de error de un envío posterior — se limpia al (re)enviar.
    setState(() => _reservaExitosa = null);
    final datos = await _modelo.confirmarReserva();
    if (datos == null || !mounted) return;
    await widget.alCrearReserva?.call();
    if (!mounted) return;
    if (widget.alConfirmar != null) {
      widget.alConfirmar!(datos);
      return;
    }
    // Sin pantalla de destino todavía (M4): banner de éxito temporal.
    setState(() => _reservaExitosa = datos);
  }

  @override
  Widget build(BuildContext context) {
    final modelo = _modelo;
    final especialidad = modelo.especialidad;
    final medico = modelo.medico;
    final horario = modelo.horario;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        primary: false,
        // .msmov-content del frame: padding 1rem con base extendida abajo.
        padding: const EdgeInsets.fromLTRB(
          AppTheme.espacioMd,
          AppTheme.espacioMd,
          AppTheme.espacioMd,
          AppTheme.espacioLg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Banner de éxito temporal (recorrida sin la pantalla del M4).
            if (_reservaExitosa case final exitosa?) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: AppTheme.espacioMd),
                child: BannerMensaje(
                  tipo: TipoBanner.exito,
                  texto: TextosReservaOrden.bannerExitoFallback(
                    VistaReserva(exitosa.reserva).codigo,
                  ),
                ),
              ),
            ],
            // Banner del mock (#errorReserva) arriba del formulario.
            if (modelo.mensajeError case final mensaje?)
              Padding(
                padding: const EdgeInsets.only(bottom: AppTheme.espacioMd),
                child: BannerMensaje(tipo: TipoBanner.error, texto: mensaje),
              ),
            SelectorEspecialidadMovil(
              opciones: modelo.especialidades,
              valor: especialidad,
              seleccionar: modelo.elegirEspecialidad,
              conPase: modelo.especialidadesConPase,
              conPaseVigente: {
                for (final nombre in modelo.especialidadesConPase)
                  if (modelo.referenciaDe(nombre) case final ref?
                      when tienePaseVigentePara(_pases.pases, ref.id))
                    nombre,
              },
            ),
            // RN-02: si la especialidad exige pase y si el paciente tiene
            // uno que sirva para el día elegido.
            if (_avisoPase case final aviso?)
              Padding(
                padding: const EdgeInsets.only(top: AppTheme.espacioSm),
                child: AvisoPaseReserva(
                  aviso: aviso,
                  // Apila «Mis pases» sobre el wizard: el back vuelve con
                  // la selección intacta.
                  onVerPases: () => abrirPantallaMovil(
                    context,
                    RutaApp.pacientePases,
                    apilar: true,
                  ),
                ),
              ),
            // Cada paso que se habilita se lleva a la vista: los médicos al
            // elegir la especialidad, el calendario al elegir el médico (y de
            // nuevo cuando termina de cargar) y el resumen al elegir horario.
            if (especialidad != null)
              MostrarAlAparecer(
                clave: especialidad,
                child: _seccionMedicos(modelo),
              ),
            if (medico != null)
              MostrarAlAparecer(
                clave: (medico.id, modelo.cargandoDisponibilidad),
                child: _seccionHorarios(modelo),
              ),
            if (horario != null)
              MostrarAlAparecer(
                clave: horario.fechaHora,
                child: Padding(
                  padding: const EdgeInsets.only(top: AppTheme.espacioMd),
                  child: ResumenSeleccionMovil(fecha: horario.fechaHora),
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(
                top: AppTheme.espacioEntreSeccionesMovil,
              ),
              child: FilledButton(
                // Protección de doble envío del mockup: deshabilitado
                // mientras viaja el alta (`enviando`, §5).
                // Sin pase válido la reserva rebotaría (RN-02): el aviso
                // de arriba explica por qué.
                onPressed: modelo.enviando || avisoBloqueaReserva(_avisoPase)
                    ? null
                    : _confirmar,
                child: Text(TextosReservaOrden.botonConfirmar),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Sección Médicos (paso 2 del mockup): tarjetas ya ordenadas por próximo
  /// disponible, con el check en la seleccionada.
  Widget _seccionMedicos(ReservarOrdenMovilViewModel modelo) {
    return Padding(
      padding: const EdgeInsets.only(top: AppTheme.espacioEntreSeccionesMovil),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            TextosReservaOrden.etiquetaMedico,
            style: AppTheme.etiquetaCampo,
          ),
          const SizedBox(height: AppTheme.espacioSm),
          for (final (indice, medico) in modelo.medicos.indexed)
            Padding(
              padding: EdgeInsets.only(
                bottom: indice < modelo.medicos.length - 1 ? 8 : 0,
              ),
              child: TarjetaMedicoMovil(
                key: ValueKey(medico.id),
                medico: medico,
                seleccionado: modelo.medico?.id == medico.id,
                seleccionar: modelo.elegirMedico,
              ),
            ),
        ],
      ),
    );
  }

  /// Sección Horarios (paso 3 del mockup): badge de selección junto al
  /// título, calendario de disponibilidad con los horarios del día elegido
  /// y el aviso del médico sin disponibilidad en las próximas semanas.
  Widget _seccionHorarios(ReservarOrdenMovilViewModel modelo) {
    final horario = modelo.horario;
    return Padding(
      padding: const EdgeInsets.only(top: AppTheme.espacioEntreSeccionesMovil),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  textosActuales.pacHorariosDisponibles,
                  style: AppTheme.etiquetaCampo,
                ),
              ),
              if (horario case final elegido?)
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.espacioSm + 2,
                      vertical: AppTheme.espacioXs,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.paleta(context).primarioSuave,
                      borderRadius: BorderRadius.circular(
                        AppTheme.radioInsignia,
                      ),
                    ),
                    child: Text(
                      // `formatearReservaTurno` del mockup: «5 de noviembre
                      // de 2026, 10:30».
                      textosActuales.pacFechaYHora(fechaLarga(elegido.fecha), horaCorta(elegido.fechaHora)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.textoInsignia,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppTheme.espacioSm),
          if (modelo.cargandoDisponibilidad)
            const Padding(
              padding: EdgeInsets.all(AppTheme.espacioMd),
              child: Center(
                child: CircularProgressIndicator(
                  key: ValueKey('cargando-horarios'),
                ),
              ),
            )
          else if (modelo.dias.isEmpty && modelo.diasCompletos.isEmpty)
            Text(
              TextosReservaOrden.sinHorariosDelMedico,
              style: AppTheme.subtituloCabeceraMovil,
            )
          else ...[
            CalendarioDisponibilidad(
              dias: modelo.dias,
              diasCompletos: modelo.diasCompletos,
              diaElegido: modelo.diaElegido,
              onElegirDia: _elegirDia,
              // Días sin pase válido en morado (RN-02).
              sinPaseValido: switch (modelo.especialidadElegida) {
                final elegida? => diasSinPaseValido(
                  requierePase: elegida.requierePase,
                  especialidadId: elegida.id,
                  pases: _pases.pases,
                ),
                null => null,
              },
            ),
            const SizedBox(height: AppTheme.espacioMd),
            if (modelo.diaSeleccionado case final dia?)
              PanelHorariosDiaMovil(
                key: _claveHorariosDia,
                dia: dia,
                horarioElegido: modelo.horario,
                seleccionar: modelo.elegirHorario,
              )
            else
              Text(
                TextosReservaOrden.elegirDiaCalendario,
                style: AppTheme.subtituloCabeceraMovil,
              ),
          ],
        ],
      ),
    );
  }
}
