// Pantalla «Reservar Orden V2» del paciente (CU 2.2, fase visual) — fiel al
// mock-up `Mock-Ups-mediSync/src/Paciente/Reservar_Orden_V2`: tarjeta blanca
// de 780px con título centrado, cascada especialidad →
// médicos → horarios (secciones ocultas hasta elegir), resumen elegido y
// confirmación.
//
// Inyección: `repositorio` llega opcional y por defecto usa la fábrica
// `crearReservaRepo()` conecta al backend. Las widget tests inyectan sus
// fakes por constructor. Nada de
// `ApiClient`/`TokenProvider` acá: pantalla y VM solo ven `ReservaRepo` +
// `ApiError` propagado.
//
// Navegación: al confirmar con éxito, la vista empuja la ruta
// `pacienteReservaConfirmada` con el paquete `DatosConfirmacionReserva`
// como `extra` (la FASE VISUAL sostiene la pantalla de confirmación).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/repositories/crear_reserva_repo.dart';
import '../../../data/repositories/pase_repo.dart';
import '../../../data/repositories/reserva_repo.dart';
import '../../../data/services/api_client.dart';
import '../../../data/services/sesion_actual.dart';
import '../../../domain/models/catalogo_reserva.dart';
import '../../../domain/models/disponibilidad.dart';
import '../../../domain/models/pase_paciente.dart';
import '../../../routing/ruta_app.dart';
import '../../componentes/banner_mensaje.dart';
import '../../componentes/boton_principal.dart';
import '../../componentes/mostrar_al_aparecer.dart';
import '../../estilos/app_theme.dart';
import '../componentes/aviso_pase_reserva.dart';
import '../pases/mis_pases_view_model.dart';
import 'componentes/calendario_disponibilidad.dart';
import 'componentes/especialidad_selector.dart';
import 'componentes/tarjeta_horarios.dart';
import 'componentes/tarjeta_medico.dart';
import 'reservar_orden_view_model.dart';
import '../../../l10n/idioma_app.dart';

class ReservarOrdenView extends StatefulWidget {
  const ReservarOrdenView({
    super.key,
    this.repositorio,
    this.sesion,
    this.repositorioPases,
    this.alCrearReserva,
  });

  /// Punto de inyección para los tests (repo demo por defecto vía fábrica).
  final ReservaRepo? repositorio;

  /// Pases del paciente para el aviso de pase de la especialidad elegida;
  /// null → HTTP con el JWT de [sesion].
  final PasesPacienteRepo? repositorioPases;

  /// Sesión real del app (mismo patrón del `sesion` de `IniciarSesionView`):
  /// la fábrica la alimenta a `TokenProviderSesion`; `null` en tests
  /// aislados → HTTP sin token → `ErrorSesion` (banner del plan §2).
  final SesionActual? sesion;

  /// Refresca el listado compartido después de confirmar una reserva.
  final Future<void> Function()? alCrearReserva;

  @override
  State<ReservarOrdenView> createState() => _ReservarOrdenViewState();
}

class _ReservarOrdenViewState extends State<ReservarOrdenView> {
  late final ReservarOrdenViewModel _modelo;

  /// Pases del paciente (aviso de pase de la especialidad elegida).
  late final MisPasesViewModel _pases = MisPasesViewModel(
    widget.repositorioPases ??
        PasesPacienteRepoHttp(
          ApiClient(
            tokenProvider: TokenProviderSesion(widget.sesion ?? SesionActual()),
          ),
        ),
  );

  /// Aviso de pase de la especialidad elegida, para el día elegido (o hoy).
  AvisoPase? get _avisoPase {
    final elegida = _especialidadElegida;
    if (elegida == null) return null;
    return evaluarPaseParaReserva(
      requierePase: elegida.requierePase,
      especialidadId: elegida.id,
      pases: _pases.pases,
      fecha: _modelo.diaElegido ?? DateTime.now(),
    );
  }

  /// La especialidad elegida con su flag de pase.
  ReferenciaEspecialidad? get _especialidadElegida {
    final id = _modelo.especialidadId;
    if (id == null) return null;
    for (final especialidad in _modelo.especialidadesConTurnos) {
      if (especialidad.id == id) return especialidad;
    }
    return null;
  }

  /// Días del calendario sin pase válido (morado), RN-02.
  bool Function(DateTime)? get _diasSinPase {
    final elegida = _especialidadElegida;
    if (elegida == null) return null;
    return diasSinPaseValido(
      requierePase: elegida.requierePase,
      especialidadId: elegida.id,
      pases: _pases.pases,
    );
  }

  // Transcripción exacta de las etiquetas del mock-up.
  static String get _titulo => textosActuales.pacReservarOrden;
  static String get _subtitulo => textosActuales.pacSeleccionaConsulta;
  static String get _etiquetaMedico => textosActuales.rolMedico;
  static String get _etiquetaHorarios => textosActuales.pacHorariosDisponibles;
  static String get _etiquetaResumen => textosActuales.pacFechaHorarioElegidos;
  static String get _textoConfirmar => textosActuales.pacConfirmarReserva;
  static String get _textoSinTurnos => textosActuales.pacSinTurnosHabilitados;
  static String get _textoReintentar => textosActuales.comunReintentar;
  static const _claveEspecialidad = 'claveEspecialidadReserva';
  static String get _textoElegirDia => textosActuales.pacEligeDiaVerde;

  /// Ancla de los horarios del día: al tocar un día la pantalla baja hasta acá.
  final _claveHorariosDia = GlobalKey();

  @override
  void initState() {
    super.initState();
    _modelo = ReservarOrdenViewModel(
      widget.repositorio ?? crearReservaRepo(sesion: widget.sesion),
    );
    _modelo.addListener(_alNotificar);
    unawaited(_modelo.cargar());
    _pases.addListener(_alNotificar);
    unawaited(_pases.cargar());
  }

  @override
  void dispose() {
    _modelo.removeListener(_alNotificar);
    _modelo.dispose();
    _pases.removeListener(_alNotificar);
    _pases.dispose();
    super.dispose();
  }

  void _alNotificar() => setState(() {});

  void _elegirDia(DiaDisponible dia) {
    _modelo.seleccionarDia(dia.fecha);
    // Tras el rebuild el panel ya existe: la pantalla baja hasta dejar su
    // borde superior arriba del todo (siempre desplaza, aunque ya asome).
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
    await _modelo.confirmar();
    final confirmacion = _modelo.confirmacion;
    if (confirmacion == null || !mounted) return;
    await widget.alCrearReserva?.call();
    if (!mounted) return;
    _modelo.limpiarConfirmacion();
    await context.pushNamed(
      RutaApp.pacienteReservaConfirmada.name,
      extra: confirmacion,
    );
  }

  @override
  Widget build(BuildContext context) {
    final pantallasAngostas = MediaQuery.sizeOf(context).width < 420;
    final paddingTarjeta = pantallasAngostas
        ? AppTheme.espacioMd
        : AppTheme.espacioXl;
    final estado = _modelo.estado;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.espacioLg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppTheme.anchoTarjetaModal,
          ),
          child: Material(
            color: AppTheme.paleta(context).superficie,
            borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
                border: Border.all(color: AppTheme.paleta(context).borde),
                boxShadow: AppTheme.sombraTarjeta,
              ),
              padding: EdgeInsets.all(paddingTarjeta),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppTheme.espacioSm,
                    runSpacing: AppTheme.espacioXs,
                    children: [
                      Text(
                        _titulo,
                        style: AppTheme.tituloTarjetaModal,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTheme.espacioXs),
                  Text(
                    _subtitulo,
                    style: AppTheme.subtituloTarjetaModal,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppTheme.espacioLg),
                  if (estado == EstadoReservar.cargando)
                    const Padding(
                      padding: EdgeInsets.all(AppTheme.espacioLg),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else ...[
                    if (_modelo.banner != null) ...[
                      BannerMensaje(
                        tipo: _modelo.banner!.$1,
                        texto: _modelo.banner!.$2,
                      ),
                      const SizedBox(height: AppTheme.espacioMd),
                    ],
                    if (estado == EstadoReservar.vacio)
                      Text(
                        _textoSinTurnos,
                        style: AppTheme.subtituloTarjetaModal,
                      )
                    else if (_modelo.catalogo == null)
                      OutlinedButton(
                        onPressed: _modelo.cargar,
                        child: Text(_textoReintentar),
                      )
                    else ...[
                      SelectorEspecialidad(
                        claveCampo: const ValueKey(_claveEspecialidad),
                        especialidades: _modelo.especialidadesConTurnos,
                        seleccionada: _modelo.especialidadId,
                        bloqueado: _modelo.calculandoAgenda,
                        pases: _pases.pases,
                        onSeleccionar: (id) =>
                            unawaited(_modelo.seleccionarEspecialidad(id)),
                      ),
                      // RN-02: si la especialidad exige pase y si el
                      // paciente tiene uno que sirva para el día elegido.
                      if (_avisoPase case final aviso?) ...[
                        const SizedBox(height: AppTheme.espacioSm),
                        AvisoPaseReserva(
                          aviso: aviso,
                          onVerPases: () =>
                              context.goNamed(RutaApp.pacientePases.name),
                        ),
                      ],
                      // Cada paso que se habilita se lleva a la vista: los
                      // médicos al elegir la especialidad, el calendario al
                      // elegir el médico (y de nuevo cuando termina de
                      // cargar) y el resumen al elegir el horario.
                      if (_modelo.especialidadId != null) ...[
                        const SizedBox(height: AppTheme.espacioLg),
                        MostrarAlAparecer(
                          clave: (
                            _modelo.especialidadId,
                            _modelo.calculandoAgenda &&
                                _modelo.medicoId == null,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                _etiquetaMedico,
                                style: AppTheme.etiquetaCampo,
                              ),
                              const SizedBox(height: AppTheme.espacioSm),
                              _seccionMedicos(),
                            ],
                          ),
                        ),
                      ],
                      if (_modelo.medicoId != null) ...[
                        const SizedBox(height: AppTheme.espacioLg),
                        MostrarAlAparecer(
                          clave: (_modelo.medicoId, _modelo.calculandoAgenda),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Etiqueta del mock con badge a la derecha —
                              // solo visible cuando hay horario elegido
                              // (display:none del HTML hasta la selección).
                              Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: AppTheme.espacioSm,
                                runSpacing: AppTheme.espacioXs,
                                children: [
                                  Text(
                                    _etiquetaHorarios,
                                    style: AppTheme.etiquetaCampo,
                                  ),
                                  if (_modelo.horarioElegido != null)
                                    _Badge(
                                      texto:
                                          ReservarOrdenViewModel.textoBadgeSeleccion(
                                            _modelo.horarioElegido!,
                                          ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: AppTheme.espacioSm),
                              _seccionHorarios(),
                            ],
                          ),
                        ),
                      ],
                      if (_modelo.horarioElegido != null) ...[
                        const SizedBox(height: AppTheme.espacioLg),
                        Text(_etiquetaResumen, style: AppTheme.etiquetaCampo),
                        const SizedBox(height: AppTheme.espacioSm),
                        MostrarAlAparecer(
                          clave: _modelo.textoResumen,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(AppTheme.espacioMd),
                            decoration: BoxDecoration(
                              color: AppTheme.paleta(context).fondoCaja,
                              borderRadius: BorderRadius.circular(
                                AppTheme.radio,
                              ),
                              border: Border.all(color: AppTheme.paleta(context).borde),
                            ),
                            child: Text(
                              _modelo.textoResumen!,
                              style: AppTheme.textoBoton.copyWith(
                                color: AppTheme.paleta(context).texto,
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: AppTheme.espacioLg),
                      BotonPrincipal(
                        texto: _textoConfirmar,
                        cargando: _modelo.estado == EstadoReservar.enviando,
                        // Sin pase válido la reserva rebotaría (RN-02): el
                        // aviso de arriba explica por qué.
                        onPressed:
                            _modelo.estado == EstadoReservar.enviando ||
                                avisoBloqueaReserva(_avisoPase)
                            ? null
                            : _confirmar,
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // -- Sección de médicos: grid responsivo del mock -------------------------

  Widget _seccionMedicos() {
    if (_modelo.calculandoAgenda) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: AppTheme.espacioSm),
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final ancho = constraints.maxWidth;
        // Mock `grid-template-columns: repeat(auto-fill, minmax(272px,1fr))`;
        // la tarjeta contenedora queda capada a 780px ⇒ máximo 2 columnas.
        final columnas =
            (ancho / (AppTheme.anchoMinimoTarjetaMedico + AppTheme.espacioSm))
                .floor()
                .clamp(1, 2);
        // Una sola columna estira las tarjetas a todo el ancho disponible
        // (pantallas angostas); con dos, ancho fijo con hueco entre medio.
        final anchoTarjeta = columnas == 1
            ? ancho
            : (ancho - (columnas - 1) * AppTheme.espacioSm) / columnas;
        return Wrap(
          spacing: AppTheme.espacioSm,
          runSpacing: AppTheme.espacioSm,
          children: [
            for (final medico in _modelo.medicos)
              SizedBox(
                width: anchoTarjeta,
                child: TarjetaMedico(
                  key: ValueKey('tarjeta-medico-${medico.medicoId}'),
                  nombre: medico.nombre,
                  urlFoto: medico.urlFoto,
                  proximoTexto: medico.proximo == null
                      ? null
                      : ReservarOrdenViewModel.textoProximo(medico.proximo!),
                  consultoriosTexto: medico.consultorios.isEmpty
                      ? textosActuales.pacConsultorioSinDefinir
                      : medico.consultorios.join(', '),
                  totalHorariosTexto:
                      textosActuales.pacHorariosLibres(medico.totalHorarios),
                  seleccionada: medico.medicoId == _modelo.medicoId,
                  onSeleccionar: () =>
                      unawaited(_modelo.seleccionarMedico(medico.medicoId)),
                ),
              ),
          ],
        );
      },
    );
  }

  // -- Sección horarios: calendario + horarios del día elegido -------------

  Widget _seccionHorarios() {
    if (_modelo.calculandoAgenda) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: AppTheme.espacioSm),
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    if (_modelo.diasDelMedico.isEmpty &&
        _modelo.diasCompletosDelMedico.isEmpty) {
      return Text(
        TextosReservarOrden.textoSinHorarios,
        style: AppTheme.textoDetalleMeta,
      );
    }
    final dia = _modelo.diaSeleccionado;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CalendarioDisponibilidad(
          dias: _modelo.diasDelMedico,
          diasCompletos: _modelo.diasCompletosDelMedico,
          diaElegido: _modelo.diaElegido,
          onElegirDia: _elegirDia,
          sinPaseValido: _diasSinPase,
        ),
        const SizedBox(height: AppTheme.espacioMd),
        if (dia == null)
          Text(_textoElegirDia, style: AppTheme.textoDetalleMeta)
        else
          PanelHorariosDia(
            key: _claveHorariosDia,
            dia: dia,
            horarioElegido: _modelo.horarioElegido,
            onElegirHorario: _modelo.seleccionarHorario,
          ),
      ],
    );
  }
}

// -- Piezas visuales menores ------------------------------------------------

/// Badge del bloque «Horarios disponibles» con lo elegido (`badgeSeleccion`
/// del mock, `rounded-pill` sobre verde sutil del plan).
class _Badge extends StatelessWidget {
  const _Badge({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.espacioMd,
        vertical: AppTheme.espacioXs + 2,
      ),
      decoration: BoxDecoration(
        color: AppTheme.paleta(context).primarioSuave,
        borderRadius: BorderRadius.circular(AppTheme.radioInsignia),
      ),
      child: Text(
        texto,
        style: AppTheme.textoInsignia.copyWith(
          color: AppTheme.paleta(context).texto,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
