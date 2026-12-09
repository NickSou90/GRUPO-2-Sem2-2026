import 'dart:async';

import 'package:flutter/material.dart';

import '../../../data/repositories/turno_repo.dart';
import '../../../data/repositories/turno_repo_http.dart';
import '../../../data/services/api_client.dart';
import '../../../data/services/sesion_actual.dart';
import '../../../domain/models/turno.dart';
import '../../componentes/avatar_usuario.dart';
import '../../componentes/banner_mensaje.dart';
import '../../componentes/boton_principal.dart';
import '../../componentes/campo_selector.dart';
import '../../componentes/selector_hora_media.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import 'alta_turno_view_model.dart';
import '../../../l10n/idioma_app.dart';

/// Pantalla «Alta de turno» (CU 4.1, actor 📋 Funcionario), según el mock-up
/// `Alta_de_Turno`.
///
/// La vista NO hace HTTP: instancia el ViewModel con un [TurnoRepo] (por
/// defecto el HTTP sobre [ApiClient]) y reacciona a sus notificaciones.
/// El token del `ApiClient` sale de la [sesion] del app (CU 1.1) vía
/// [TokenProviderSesion]; sin sesión, el `ApiClient` lanza `ErrorSesion`.
/// En los tests el repo entra por [repositorio] — método constructor del
/// `ApiClient` con su `TokenProvider` (ver `token_provider.dart`).
class AltaTurnoView extends StatefulWidget {
  const AltaTurnoView({super.key, this.repositorio, this.sesion});

  final TurnoRepo? repositorio;

  /// Sesión iniciada del app (single instancia en memoria, CU 1.1);
  /// `null` en tests sin sesión → el `ApiClient` lanza `ErrorSesion`.
  final SesionActual? sesion;

  @override
  State<AltaTurnoView> createState() => _AltaTurnoViewState();
}

class _AltaTurnoViewState extends State<AltaTurnoView> {
  // Textos del mock-up, centralizados como constantes (nada mágico
  // repetido); los de banner los produce el ViewModel (`TextosAltaTurno`).
  static String get _eyebrow => textosActuales.funEtiquetaAtencionSemanal;
  static String get _titulo => textosActuales.funAltaTurno;
  static String get _subtitulo => textosActuales.funAltaTurnoExplicacion;
  static String get _tituloDatos => textosActuales.funDatosTurno;
  static String get _tituloExito => textosActuales.funTurnoRegistrado;
  static String get _etiquetaDia => textosActuales.funDiaSemana;
  static String get _etiquetaEspecialidad => textosActuales.comunEspecialidad;
  static String get _etiquetaHoraInicio => textosActuales.funHoraInicio;
  static String get _etiquetaHoraFin => textosActuales.funHoraFin;
  static String get _etiquetaMedico => textosActuales.rolMedico;
  static String get _etiquetaConsultorio => textosActuales.comunConsultorio;
  static String get _placeholderDia => textosActuales.funSeleccionarDia;
  static String get _placeholderEspecialidad => textosActuales.pacSeleccionarEspecialidad;
  static String get _placeholderMedico => textosActuales.funSeleccionarMedico;
  static String get _placeholderConsultorio => textosActuales.funSeleccionarConsultorio;
  static String get _placeholderMedicoSinEspecialidad => textosActuales.funEspecialidadPrimero;
  static String get _ayudaMedicoVacio => textosActuales.funSinMedicosEspecialidad;
  static String get _mensajeDia => textosActuales.funSeleccionaDia;
  static String get _mensajeEspecialidad => textosActuales.funSeleccionaEspecialidad;
  static String get _mensajeHora => textosActuales.funSeleccionaHora;
  static String get _mensajeMedico => textosActuales.funSeleccionaMedico;
  static String get _mensajeConsultorio => textosActuales.funSeleccionaConsultorio;
  static String get _botonLimpiar => textosActuales.comunLimpiar;
  static String get _botonAlta => textosActuales.funDarDeAltaTurno;
  static String get _botonReintentar => textosActuales.comunReintentar;
  static String get _botonVerTurnos => textosActuales.funVerTurnosAtencion;
  // Etiquetas del resumen de éxito (mock: <dt> del <dl>).
  static String get _resumenDia => textosActuales.funDia;
  static String get _resumenHorario => textosActuales.funHorario;
  static String get _resumenMedico => textosActuales.rolMedico;
  static String get _resumenEspecialidad => textosActuales.comunEspecialidad;
  static String get _resumenConsultorio => textosActuales.comunConsultorio;
  static String get _resumenNumeros => textosActuales.funNumerosDisponibles;

  late final AltaTurnoViewModel _modelo;

  final _formKey = GlobalKey<FormState>();
  final _controlHoraInicio = TextEditingController();
  final _controlHoraFin = TextEditingController();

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
              // Sin sesión inyectada (tests aislados) se usa una vacía: sin
              // tokens de prueba, igual que las fábricas de los demás repos.
              tokenProvider: TokenProviderSesion(
                widget.sesion ?? SesionActual(),
              ),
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
    _modelo.dispose();
    super.dispose();
  }

  /// Acceso al ViewModel para los widget tests (los pickers nativos y los
  /// menús de selección no se conducen cómodamente desde un tester).
  AltaTurnoViewModel get modelo => _modelo;

  /// El shell de funcionario (`rutas_roles.dart`) aporta el `Scaffold` con
  /// la `NavbarFuncionario` y el `SafeArea`: esta vista es sólo el cuerpo
  /// del shell (arquitectura de navegación de `origin/Frontend`).
  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.espacioLg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppTheme.anchoContenido),
          child: ListenableBuilder(
            listenable: _modelo,
            builder: (context, _) => _cuerpo(context),
          ),
        ),
      ),
    );
  }

  Widget _cuerpo(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(_eyebrow, style: Theme.of(context).textTheme.bodyMedium),
        Text(_titulo, style: Theme.of(context).textTheme.headlineLarge),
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
            padding: const EdgeInsets.symmetric(vertical: AppTheme.espacioMd),
            child: OutlinedButton(
              onPressed: () => _modelo.cargarFormulario(),
              child: Text(_botonReintentar),
            ),
          ),
          _ => _tarjetaFormulario(context),
        },
        if (_modelo.exito case final turno?) ..._seccionExito(context, turno),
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
                    onChanged: bloqueado ? null : (valor) => setState(() {}),
                    textoVacio: _placeholderDia,
                    validator: (valor) => valor == null ? _mensajeDia : null,
                  ),
                ),
                const SizedBox(width: AppTheme.espacioMd),
                Expanded(
                  child: CampoSelector<int>(
                    claveCampo: _claveEspecialidad,
                    etiqueta: _etiquetaEspecialidad,
                    items: [
                      for (final especialidad in datos.especialidades)
                        OpcionSelector(especialidad.id, especialidad.texto),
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
            _lineaNumeros(),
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
                        OpcionSelector(
                          consultorio.id,
                          _textoConsultorio(consultorio),
                        ),
                    ],
                    onChanged: bloqueado ? null : (id) => setState(() {}),
                    textoVacio: _placeholderConsultorio,
                    validator: (valor) =>
                        valor == null ? _mensajeConsultorio : null,
                  ),
                ),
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
                  child: Text(_botonLimpiar),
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

  /// Campo de solo lectura que abre el selector de hora en punto o y media
  /// ([mostrarSelectorHoraMedia]); el texto mostrado es «HH:mm».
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
        for (final medico in medicos)
          OpcionSelector(
            medico.id,
            medico.texto,
            icono: AvatarPersona(
              key: ValueKey('avatar-medico-${medico.id}'),
              url: medico.urlFoto,
              nombre: medico.texto,
              radio: AppTheme.radioAvatarListaChico,
            ),
          ),
      ],
      onChanged:
          _modelo.puedeElegirMedico && _modelo.estado != EstadoAlta.enviando
          ? (id) => setState(() {})
          : null,
      textoVacio: conEspecialidad
          ? _placeholderMedico
          : _placeholderMedicoSinEspecialidad,
      ayuda: conEspecialidad && medicos.isEmpty ? _ayudaMedicoVacio : null,
      validator: (valor) => valor == null ? _mensajeMedico : null,
    );
  }

  /// Texto de cada opción del select de consultorio: «Consultorio N · Piso
  /// P». El número solo NO distingue consultorios que comparten número en
  /// pisos distintos, así que el piso viaja siempre que el backend lo
  /// reporte (mismo formato que la pantalla «Turnos por consultorio»).
  String _textoConsultorio(Referencia consultorio) {
    final piso = consultorio.piso;
    return piso == null
        ? consultorio.texto
        : '${consultorio.texto} · ${textosActuales.funPiso(piso)}';
  }

  /// Línea informativa de solo lectura con el cupo automático calculado por
  /// el ViewModel (`numerosCalculados`, 1 número cada 30 minutos). Sólo es
  /// ayuda visual: NO es campo, NO valida, NO bloquea el envío; los tests
  /// la localizan por key, no por texto.
  Widget _lineaNumeros() {
    final numeros = _modelo.numerosCalculados;
    final texto = numeros == null
        ? '${TextosAltaTurno.textoNumeros}'
              '${TextosAltaTurno.textoNumerosPendiente}'
        : '${TextosAltaTurno.textoNumeros}$numeros '
              '${TextosAltaTurno.textoNumerosDetalle}';

    return Padding(
      key: const Key('texto-numeros'),
      padding: const EdgeInsets.only(bottom: AppTheme.espacioMd),
      child: Text(texto, style: AppTheme.textoAyudaCampo),
    );
  }

  /// Selector propio en la grilla de 30 minutos (D-2): sólo deja elegir
  /// horas en punto o y media, igual que valida el backend. La elección pasa
  /// al ViewModel (TimeOfDay) y el campo muestra «HH:mm».
  Future<void> _elegirHora({required bool inicio}) async {
    final actual = inicio ? _modelo.horaInicio : _modelo.horaFin;
    final elegida = await mostrarSelectorHoraMedia(
      context: context,
      horaInicial: actual,
      titulo: inicio ? _etiquetaHoraInicio : _etiquetaHoraFin,
    );
    if (!mounted) return;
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
    });
  }

  List<Widget> _seccionExito(BuildContext context, Turno turno) {
    final datos = _modelo.datosFormulario;
    final medico = _referencia(datos?.medicos, turno.medicoId);
    final especialidad = _referencia(
      datos?.especialidades,
      turno.especialidadId,
    );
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
            _par(
              context,
              _resumenConsultorio,
              // Mismo texto que el select: «Consultorio N · Piso P».
              consultorio == null ? '—' : _textoConsultorio(consultorio),
            ),
            _par(context, _resumenNumeros, '${turno.capacidadMaxima}'),
            const SizedBox(height: AppTheme.espacioMd),
            OutlinedButton(
              onPressed:
                  null, // Se habilita con el merge del CU 4.2 (ruta suspender).
              child: Text(_botonVerTurnos),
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
