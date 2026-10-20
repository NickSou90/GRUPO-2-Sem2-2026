import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../data/repositories/turno_repo.dart';
import '../../../data/repositories/turno_repo_http.dart';
import '../../../data/services/api_client.dart';
import '../../../data/services/token_provider.dart';
import '../../../domain/models/turno.dart';
import '../../../routing/ruta_app.dart';
import '../../componentes/banner_mensaje.dart';
import '../../componentes/boton_principal.dart';
import '../../componentes/campo_selector.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import '../componentes/navbar_funcionario.dart';
import 'alta_turno_view_model.dart';

/// Pantalla «Alta de turno» (CU 4.1, actor 📋 Funcionario), según el mock-up
/// `Alta_de_Turno`.
///
/// La vista NO hace HTTP: instancia el ViewModel con un [TurnoRepo] (por
/// defecto el HTTP sobre [ApiClient]) y reacciona a sus notificaciones.
/// En los tests el repo entra por [repositorio] — método constructor del
/// `ApiClient` con su `TokenProvider` (ver `token_provider.dart`).
class AltaTurnoView extends StatefulWidget {
  const AltaTurnoView({super.key, this.repositorio});

  final TurnoRepo? repositorio;

  @override
  State<AltaTurnoView> createState() => _AltaTurnoViewState();
}

class _AltaTurnoViewState extends State<AltaTurnoView> {
  // Textos del mock-up, centralizados como constantes (nada mágico
  // repetido); los de banner los produce el ViewModel (`TextosAltaTurno`).
  static const _eyebrow = 'Funcionario · Atención semanal';
  static const _titulo = 'Alta de turno';
  static const _subtitulo =
      'Registra un horario de atención que se repetirá cada semana.';
  static const _tituloDatos = 'Datos del turno';
  static const _tituloExito = 'Turno registrado';
  static const _etiquetaDia = 'Día de la semana';
  static const _etiquetaEspecialidad = 'Especialidad';
  static const _etiquetaHoraInicio = 'Hora de inicio';
  static const _etiquetaHoraFin = 'Hora de fin';
  static const _etiquetaMedico = 'Médico';
  static const _etiquetaConsultorio = 'Consultorio';
  static const _etiquetaCapacidad = 'Cantidad máxima de números';
  static const _placeholderDia = 'Seleccionar día';
  static const _placeholderEspecialidad = 'Seleccionar especialidad';
  static const _placeholderMedico = 'Seleccionar médico';
  static const _placeholderConsultorio = 'Seleccionar consultorio';
  static const _placeholderMedicoSinEspecialidad =
      'Selecciona una especialidad primero';
  static const _placeholderCapacidad = 'Ej.: 12';
  static const _ayudaCapacidad =
      'Cantidad de pacientes que podrán reservar por jornada.';
  static const _ayudaMedicoVacio = 'No hay médicos registrados para esta especialidad.';
  static const _mensajeDia = 'Selecciona el día';
  static const _mensajeEspecialidad = 'Selecciona la especialidad';
  static const _mensajeHora = 'Selecciona la hora';
  static const _mensajeMedico = 'Selecciona el médico';
  static const _mensajeConsultorio = 'Selecciona el consultorio';
  static const _mensajeCapacidad = 'Ingresa la cantidad de números';
  static const _mensajeCapacidadRango = 'Entre 1 y 100';
  static const _botonLimpiar = 'Limpiar';
  static const _botonAlta = 'Dar de alta turno';
  static const _botonReintentar = 'Reintentar';
  static const _botonVerTurnos = 'Ver turnos de atención';
  // Etiquetas del resumen de éxito (mock: <dt> del <dl>).
  static const _resumenDia = 'Día';
  static const _resumenHorario = 'Horario';
  static const _resumenMedico = 'Médico';
  static const _resumenEspecialidad = 'Especialidad';
  static const _resumenConsultorio = 'Consultorio';
  static const _resumenNumeros = 'Números disponibles';

  static const _capacidadMinima = 1;
  static const _capacidadMaxima = 100;

  late final AltaTurnoViewModel _modelo;

  final _formKey = GlobalKey<FormState>();
  final _controlHoraInicio = TextEditingController();
  final _controlHoraFin = TextEditingController();
  final _controlCapacidad = TextEditingController();

  // Estado interno de los selects (semántica `FormField`): el valor se lee
  // y se limpia con sus claves; la vista no duplica la selección.
  final _claveDia = GlobalKey<FormFieldState<DiaSemana>>();
  final _claveEspecialidad = GlobalKey<FormFieldState<int>>();
  final _claveMedico = GlobalKey<FormFieldState<int>>();
  final _claveConsultorio = GlobalKey<FormFieldState<int>>();

  @override
  void initState() {
    super.initState();
    _modelo = AltaTurnoViewModel(
      widget.repositorio ??
          TurnoRepoHttp(
            ApiClient(
              // STUB session — el módulo de sesión todavía no existe (ver
              // token_provider.dart); misma construcción que en los tests.
              tokenProvider: const TokenProviderFijo('jwt-de-prueba'),
            ),
          ),
    );
    // La carga inicial es asíncrona: el VM notifica al terminar y la vista
    // redibuja (cargando → formulario o aviso + Reintentar).
    unawaited(_modelo.cargarFormulario());
  }

  @override
  void dispose() {
    _controlHoraInicio.dispose();
    _controlHoraFin.dispose();
    _controlCapacidad.dispose();
    _modelo.dispose();
    super.dispose();
  }

  /// Acceso al ViewModel para los widget tests (los pickers nativos y los
  /// menús de selección no se conducen cómodamente desde un tester).
  AltaTurnoViewModel get modelo => _modelo;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: NavbarFuncionario(
        seccionActual: SeccionFuncionario.altaTurno,
        onSeleccionar: (seccion) {
          switch (seccion) {
            case SeccionFuncionario.inicio:
              context.goNamed(RutaApp.funcionario.name);
            case SeccionFuncionario.altaTurno:
              context.goNamed(RutaApp.funcionarioAltaTurno.name);
            case SeccionFuncionario.suspenderTurno:
              break; // Se habilita con el merge del CU 4.2.
            case SeccionFuncionario.emitirOrden:
              break; // Fuera del brief F2.
          }
        },
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppTheme.espacioLg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppTheme.anchoContenido,
              ),
              child: ListenableBuilder(
                listenable: _modelo,
                builder: (context, _) => _cuerpo(context),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _cuerpo(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _eyebrow,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        Text(
          _titulo,
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        const SizedBox(height: AppTheme.espacioSm),
        Text(_subtitulo, style: Theme.of(context).textTheme.bodyMedium),
        if (_modelo.banner case final banner?) ...[
          const SizedBox(height: AppTheme.espacioLg),
          BannerMensaje(tipo: banner.$1, texto: banner.$2),
        ],
        const SizedBox(height: AppTheme.espacioLg),
        switch (_modelo.estado) {
          EstadoAlta.cargandoFormulario => const Padding(
              padding: EdgeInsets.symmetric(vertical: AppTheme.espacioXl),
              child: Center(child: CircularProgressIndicator()),
            ),
          EstadoAlta.listo when _modelo.datosFormulario == null => Padding(
              padding: const EdgeInsets.symmetric(
                vertical: AppTheme.espacioMd,
              ),
              child: OutlinedButton(
                onPressed: () => _modelo.cargarFormulario(),
                child: const Text(_botonReintentar),
              ),
            ),
          _ => _tarjetaFormulario(context),
        },
        if (_modelo.exito case final turno?)
          ..._seccionExito(context, turno),
      ],
    );
  }

  Widget _tarjetaFormulario(BuildContext context) {
    final datos = _modelo.datosFormulario!;
    final bloqueado = _modelo.estado == EstadoAlta.enviando;

    return Tarjeta(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_tituloDatos, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppTheme.espacioLg),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: CampoSelector<DiaSemana>(
                    claveCampo: _claveDia,
                    etiqueta: _etiquetaDia,
                    items: [
                      for (final dia in DiaSemana.values)
                        OpcionSelector(dia, dia.etiqueta),
                    ],
                    onChanged: bloqueado
                        ? null
                        : (valor) => setState(() {}),
                    textoVacio: _placeholderDia,
                    validator: (valor) =>
                        valor == null ? _mensajeDia : null,
                  ),
                ),
                const SizedBox(width: AppTheme.espacioMd),
                Expanded(
                  child: CampoSelector<int>(
                    claveCampo: _claveEspecialidad,
                    etiqueta: _etiquetaEspecialidad,
                    items: [
                      for (final especialidad in datos.especialidades)
                        OpcionSelector(
                          especialidad.id,
                          especialidad.texto,
                        ),
                    ],
                    onChanged: bloqueado
                        ? null
                        : (id) {
                            // Cascada del mock-up: en especialidad nueva la
                            // selección de médico queda sin valor; se resetea
                            // ANTES de renderizar la lista filtrada.
                            _claveMedico.currentState?.reset();
                            setState(() {});
                            _modelo.seleccionarEspecialidad(id);
                          },
                    textoVacio: _placeholderEspecialidad,
                    validator: (valor) =>
                        valor == null ? _mensajeEspecialidad : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.espacioMd),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _campoHora(inicio: true)),
                const SizedBox(width: AppTheme.espacioMd),
                Expanded(child: _campoHora(inicio: false)),
              ],
            ),
            const SizedBox(height: AppTheme.espacioMd),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _campoMedico()),
                const SizedBox(width: AppTheme.espacioMd),
                Expanded(
                  child: CampoSelector<int>(
                    claveCampo: _claveConsultorio,
                    etiqueta: _etiquetaConsultorio,
                    items: [
                      for (final consultorio in datos.consultorios)
                        OpcionSelector(consultorio.id, consultorio.texto),
                    ],
                    onChanged: bloqueado
                        ? null
                        : (id) => setState(() {}),
                    textoVacio: _placeholderConsultorio,
                    validator: (valor) =>
                        valor == null ? _mensajeConsultorio : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.espacioMd),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    key: const Key('campo-capacidad'),
                    controller: _controlCapacidad,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    decoration: const InputDecoration(
                      labelText: _etiquetaCapacidad,
                      hintText: _placeholderCapacidad,
                      helperText: _ayudaCapacidad,
                    ),
                    validator: _validarCapacidad,
                  ),
                ),
                const Expanded(child: SizedBox.shrink()),
              ],
            ),
            const SizedBox(height: AppTheme.espacioXl),
            const Divider(),
            const SizedBox(height: AppTheme.espacioMd),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  onPressed: bloqueado ? null : _limpiar,
                  child: const Text(_botonLimpiar),
                ),
                const SizedBox(width: AppTheme.espacioMd),
                BotonPrincipal(
                  texto: _botonAlta,
                  icono: Icons.add_circle_outline,
                  cargando: bloqueado,
                  onPressed: bloqueado ? null : _enviar,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Campo de solo lectura para el selector nativo de hora (el mock tiene
  /// `input type="time"`); el texto mostrado es «HH:mm».
  Widget _campoHora({required bool inicio}) {
    final etiqueta = inicio ? _etiquetaHoraInicio : _etiquetaHoraFin;
    final control = inicio ? _controlHoraInicio : _controlHoraFin;
    final bloqueado = _modelo.estado == EstadoAlta.enviando;

    return TextFormField(
      key: Key(inicio ? 'campo-hora-inicio' : 'campo-hora-fin'),
      controller: control,
      readOnly: true,
      enabled: !bloqueado,
      decoration: InputDecoration(
        labelText: etiqueta,
        suffixIcon: const Icon(Icons.access_time_outlined),
      ),
      validator: (valor) =>
          (valor == null || valor.isEmpty) ? _mensajeHora : null,
      onTap: bloqueado ? null : () => _elegirHora(inicio: inicio),
    );
  }

  Widget _campoMedico() {
    final medicos = _modelo.medicosFiltrados;
    final conEspecialidad = _modelo.especialidadSeleccionada != null;

    return CampoSelector<int>(
      claveCampo: _claveMedico,
      etiqueta: _etiquetaMedico,
      items: [
        for (final medico in medicos) OpcionSelector(medico.id, medico.texto),
      ],
      onChanged: _modelo.puedeElegirMedico &&
              _modelo.estado != EstadoAlta.enviando
          ? (id) => setState(() {})
          : null,
      textoVacio: conEspecialidad
          ? _placeholderMedico
          : _placeholderMedicoSinEspecialidad,
      ayuda: conEspecialidad && medicos.isEmpty ? _ayudaMedicoVacio : null,
      validator: (valor) => valor == null ? _mensajeMedico : null,
    );
  }

  String? _validarCapacidad(String? valor) {
    final numero = int.tryParse(valor ?? '');
    if (numero == null) return _mensajeCapacidad;
    if (numero < _capacidadMinima || numero > _capacidadMaxima) {
      return _mensajeCapacidadRango;
    }
    return null;
  }

  /// `showTimePicker` nativo (mock-up: pickers de Material; sin paquetes
  /// externos). La elección pasa al ViewModel (TimeOfDay) y el campo muestra
  /// «HH:mm».
  Future<void> _elegirHora({required bool inicio}) async {
    final actual = inicio ? _modelo.horaInicio : _modelo.horaFin;
    final elegida = await showTimePicker(
      context: context,
      initialTime: actual ?? const TimeOfDay(hour: 9, minute: 0),
    );
    if (elegida == null) return;
    setState(() {
      (inicio ? _controlHoraInicio : _controlHoraFin).text =
          AltaTurnoViewModel.textoDeHora(elegida);
    });
    if (inicio) {
      _modelo.seleccionarHoraInicio(elegida);
    } else {
      _modelo.seleccionarHoraFin(elegida);
    }
  }

  /// Al pulsar «Dar de alta turno»: se marcan los campos con mensajes cortos
  /// y el ViewModel re-valida todo el formulario (banner del mock) antes de
  /// llamar al backend — preventiva, sin sorpresas.
  Future<void> _enviar() async {
    _formKey.currentState?.validate();
    await _modelo.enviar(
      dia: _claveDia.currentState?.value,
      especialidadId: _modelo.especialidadSeleccionada,
      medicoId: _claveMedico.currentState?.value,
      consultorioId: _claveConsultorio.currentState?.value,
      horaInicio: _modelo.horaInicio,
      horaFin: _modelo.horaFin,
      capacidadMaxima: int.tryParse(_controlCapacidad.text),
    );
    if (_modelo.exito != null) {
      // Éxito (201): formulario limpio para el próximo alta (mock-up:
      // `form.reset()` + sección «Turno registrado»).
      _resetearFormulario();
    }
  }

  /// «Limpiar»: reinicia el formulario, oculta banner y sección de éxito, y
  /// re-deshabilita el médico (cascada del mock-up).
  void _limpiar() {
    _modelo.limpiarFormulario();
    _resetearFormulario();
  }

  void _resetearFormulario() {
    setState(() {
      _claveDia.currentState?.reset();
      _claveEspecialidad.currentState?.reset();
      _claveMedico.currentState?.reset();
      _claveConsultorio.currentState?.reset();
      _controlHoraInicio.clear();
      _controlHoraFin.clear();
      _controlCapacidad.clear();
    });
  }

  List<Widget> _seccionExito(BuildContext context, Turno turno) {
    final datos = _modelo.datosFormulario;
    final medico = _referencia(datos?.medicos, turno.medicoId);
    final especialidad = _referencia(datos?.especialidades, turno.especialidadId);
    final consultorio = _referencia(datos?.consultorios, turno.consultorioId);

    return [
      const SizedBox(height: AppTheme.espacioLg),
      Tarjeta(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_tituloExito, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppTheme.espacioLg),
            _par(context, _resumenDia, turno.diaSemana.etiqueta),
            _par(context, _resumenHorario, turno.franja),
            _par(
              context,
              _resumenMedico,
              // Si el catálogo no está cargado el texto no se resuelve.
              medico?.texto ?? '—',
            ),
            _par(context, _resumenEspecialidad, especialidad?.texto ?? '—'),
            _par(context, _resumenConsultorio, consultorio?.texto ?? '—'),
            _par(context, _resumenNumeros, '${turno.capacidadMaxima}'),
            const SizedBox(height: AppTheme.espacioMd),
            OutlinedButton(
              onPressed: null, // Se habilita con el merge del CU 4.2 (ruta suspender).
              child: const Text(_botonVerTurnos),
            ),
          ],
        ),
      ),
    ];
  }

  Widget _par(BuildContext context, String etiqueta, String valor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.espacioSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(etiqueta, style: Theme.of(context).textTheme.bodyMedium),
          Text(valor, style: Theme.of(context).textTheme.bodyLarge),
        ],
      ),
    );
  }

  /// Resuelve un ID del `TurnoDTO` desnormalizado contra el catálogo cargado.
  static Referencia? _referencia(List<Referencia>? catalogo, int? id) {
    if (catalogo == null || id == null) return null;
    for (final referencia in catalogo) {
      if (referencia.id == id) return referencia;
    }
    return null;
  }
}
