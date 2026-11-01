// Pantalla «Reservar Orden V2» del paciente (CU 2.2, fase visual) — fiel al
// mock-up `Mock-Ups-mediSync/src/Paciente/Reservar_Orden_V2`: tarjeta blanca
// de 780px con título centrado + insignia «V2», cascada especialidad →
// médicos → horarios (secciones ocultas hasta elegir), resumen elegido y
// confirmación.
//
// Inyección: `repositorio` llega opcional y por defecto usa la fábrica
// `crearReservaRepo()` (plan §4.3) — HTTP por defecto y `MEDISYNC_DEMO=true`
// para el demo. Las widget tests inyectan sus fakes por constructor. Nada de
// `ApiClient`/`TokenProvider` acá: pantalla y VM solo ven `ReservaRepo` +
// `ApiError` propagado.
//
// Navegación: al confirmar con éxito, la vista empuja la ruta
// `pacienteReservaConfirmada` con el paquete `DatosConfirmacionReserva`
// como `extra` (la FASE VISUAL sostiene la pantalla de confirmación).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/crear_reserva_repo.dart';
import '../../../../data/repositories/reserva_repo.dart';
import '../../../../data/services/sesion_actual.dart';
import '../../../../routing/ruta_app.dart';
import '../../componentes/banner_mensaje.dart';
import '../../componentes/boton_principal.dart';
import '../../estilos/app_theme.dart';
import 'componentes/especialidad_selector.dart';
import 'componentes/tarjeta_horarios.dart';
import 'componentes/tarjeta_medico.dart';
import 'reservar_orden_view_model.dart';

class ReservarOrdenView extends StatefulWidget {
  const ReservarOrdenView({super.key, this.repositorio, this.sesion});

  /// Punto de inyección para los tests (repo demo por defecto vía fábrica).
  final ReservaRepo? repositorio;

  /// Sesión real del app (mismo patrón del `sesion` de `IniciarSesionView`):
  /// la fábrica la alimenta a `TokenProviderSesion`; `null` en tests
  /// aislados → HTTP sin token → `ErrorSesion` (banner del plan §2).
  final SesionActual? sesion;

  @override
  State<ReservarOrdenView> createState() => _ReservarOrdenViewState();
}

class _ReservarOrdenViewState extends State<ReservarOrdenView> {
  late final ReservarOrdenViewModel _modelo;

  // Transcripción exacta de las etiquetas del mock-up.
  static const _titulo = 'Reservar Orden';
  static const _insigniaVersion = 'V2';
  static const _subtitulo = 'Selecciona tu consulta médica';
  static const _etiquetaMedico = 'Médico';
  static const _etiquetaHorarios = 'Horarios disponibles';
  static const _etiquetaResumen = 'Fecha y horario elegidos';
  static const _textoConfirmar = 'Confirmar Reserva';
  static const _textoSinTurnos =
      'No hay turnos habilitados para reservar en este momento.';
  static const _textoReintentar = 'Reintentar';
  static const _claveEspecialidad = 'claveEspecialidadReserva';

  @override
  void initState() {
    super.initState();
    _modelo = ReservarOrdenViewModel(
      widget.repositorio ?? crearReservaRepo(sesion: widget.sesion),
    );
    _modelo.addListener(_alNotificar);
    unawaited(_modelo.cargar());
  }

  @override
  void dispose() {
    _modelo.removeListener(_alNotificar);
    _modelo.dispose();
    super.dispose();
  }

  void _alNotificar() => setState(() {});

  Future<void> _confirmar() async {
    await _modelo.confirmar();
    final confirmacion = _modelo.confirmacion;
    if (confirmacion == null || !mounted) return;
    _modelo.limpiarConfirmacion();
    await context.pushNamed(
      RutaApp.pacienteReservaConfirmada.name,
      extra: confirmacion,
    );
  }

  @override
  Widget build(BuildContext context) {
    final pantallasAngostas = MediaQuery.sizeOf(context).width < 420;
    final paddingTarjeta =
        pantallasAngostas ? AppTheme.espacioMd : AppTheme.espacioXl;
    final estado = _modelo.estado;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.espacioLg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppTheme.anchoTarjetaModal,
          ),
          child: Material(
            color: AppTheme.superficie,
            borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
                border: Border.all(color: AppTheme.borde),
                boxShadow: AppTheme.sombraTarjeta,
              ),
              padding: EdgeInsets.all(paddingTarjeta),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Encabezado del mock: título centrado + insignia «V2».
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
                      _Insignia(texto: _insigniaVersion),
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
                      Text(_textoSinTurnos,
                          style: AppTheme.subtituloTarjetaModal)
                    else if (_modelo.catalogo == null)
                      OutlinedButton(
                        onPressed: _modelo.cargar,
                        child: const Text(_textoReintentar),
                      )
                    else ...[
                      SelectorEspecialidad(
                        claveCampo: const ValueKey(_claveEspecialidad),
                        especialidades: _modelo.especialidadesConTurnos,
                        seleccionada: _modelo.especialidadId,
                        bloqueado: _modelo.calculandoAgenda,
                        onSeleccionar: (id) =>
                            unawaited(_modelo.seleccionarEspecialidad(id)),
                      ),
                      if (_modelo.especialidadId != null) ...[
                        const SizedBox(height: AppTheme.espacioLg),
                        Text(_etiquetaMedico, style: AppTheme.etiquetaCampo),
                        const SizedBox(height: AppTheme.espacioSm),
                        _seccionMedicos(),
                      ],
                      if (_modelo.medicoId != null) ...[
                        const SizedBox(height: AppTheme.espacioLg),
                        // Etiqueta del mock con badge a la derecha — solo
                        // visible cuando hay horario elegido (display:none
                        // del HTML hasta la selección).
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppTheme.espacioSm,
                          runSpacing: AppTheme.espacioXs,
                          children: [
                            Text(_etiquetaHorarios,
                                style: AppTheme.etiquetaCampo),
                            if (_modelo.horarioElegido != null)
                              _Badge(
                                texto: ReservarOrdenViewModel
                                    .textoBadgeSeleccion(
                                        _modelo.horarioElegido!),
                              ),
                          ],
                        ),
                        const SizedBox(height: AppTheme.espacioSm),
                        _seccionHorarios(),
                      ],
                      if (_modelo.horarioElegido != null) ...[
                        const SizedBox(height: AppTheme.espacioLg),
                        Text(_etiquetaResumen, style: AppTheme.etiquetaCampo),
                        const SizedBox(height: AppTheme.espacioSm),
                        Container(
                          width: double.infinity,
                          padding:
                              const EdgeInsets.all(AppTheme.espacioMd),
                          decoration: BoxDecoration(
                            color: AppTheme.fondoCaja,
                            borderRadius:
                                BorderRadius.circular(AppTheme.radio),
                            border: Border.all(color: AppTheme.borde),
                          ),
                          child: Text(
                            _modelo.textoResumen!,
                            style: AppTheme.textoBoton.copyWith(
                              color: AppTheme.texto,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: AppTheme.espacioLg),
                      BotonPrincipal(
                        texto: _textoConfirmar,
                        cargando: _modelo.estado == EstadoReservar.enviando,
                        onPressed: _modelo.estado == EstadoReservar.enviando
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
        final columnas = (ancho /
                (AppTheme.anchoMinimoTarjetaMedico + AppTheme.espacioSm))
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
                  nombre: medico.nombre,
                  proximoTexto: medico.proximo == null
                      ? null
                      : ReservarOrdenViewModel.textoProximo(medico.proximo!),
                  consultoriosTexto:
                      medico.consultorios.isEmpty
                          ? 'Consultorio sin definir'
                          : medico.consultorios.join(', '),
                  totalHorariosTexto:
                      '${medico.totalHorarios} ${medico.totalHorarios == 1 ? 'horario' : 'horarios'} libre${medico.totalHorarios == 1 ? '' : 's'}',
                  seleccionada: medico.medicoId == _modelo.medicoId,
                  onSeleccionar: () => unawaited(
                      _modelo.seleccionarMedico(medico.medicoId)),
                ),
              ),
          ],
        );
      },
    );
  }

  // -- Sección horarios: tarjetas de fecha con desplegable integrado --------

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
    if (_modelo.diasDelMedico.isEmpty) {
      return Text(
        TextosReservarOrden.textoSinHorarios,
        style: AppTheme.textoDetalleMeta,
      );
    }
    return Column(
      children: [
        for (final dia in _modelo.diasDelMedico) ...[
          TarjetaHorarios(
            dia: dia,
            horarioElegido: _modelo.horarioElegido,
            onElegirHorario: _modelo.seleccionarHorario,
          ),
          const SizedBox(height: AppTheme.espacioSm),
        ],
      ],
    );
  }
}

// -- Piezas visuales menores ------------------------------------------------

/// Insignia «V2» del título: pill sutil con texto primario (mock
/// `badge text-bg-warning-subtle` ajustado al plan §9: fondo `fondoCaja` +
/// `textoInsignia` primario).
class _Insignia extends StatelessWidget {
  const _Insignia({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.espacioSm,
        vertical: AppTheme.espacioXs + 2,
      ),
      decoration: BoxDecoration(
        color: AppTheme.fondoCaja,
        border: Border.all(color: AppTheme.borde),
        borderRadius: BorderRadius.circular(AppTheme.radioInsignia),
      ),
      child: Text(
        texto,
        style: AppTheme.textoInsignia.copyWith(color: AppTheme.primario),
      ),
    );
  }
}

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
        color: AppTheme.primarioSuave,
        borderRadius: BorderRadius.circular(AppTheme.radioInsignia),
      ),
      child: Text(
        texto,
        style: AppTheme.textoInsignia.copyWith(
          color: AppTheme.texto,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
