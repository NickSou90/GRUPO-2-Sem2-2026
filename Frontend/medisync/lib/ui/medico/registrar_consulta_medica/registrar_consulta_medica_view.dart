import 'package:flutter/material.dart';

import '../../../data/repositories/consulta_repo.dart';
import '../../../data/repositories/especialidad_repo.dart';
import '../../../data/repositories/historia_clinica_medico_repo.dart';
import '../../../domain/models/antecedentes_paciente.dart';
import '../../../domain/models/catalogos.dart';
import '../../../domain/models/pase_consulta.dart';
import '../componentes/seccion_pases.dart';
import '../../../data/services/api_error.dart';
import '../../../data/services/sesion_actual.dart';
import '../../componentes/banner_mensaje.dart';
import '../../../domain/models/agenda.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import '../turnos/agenda_medica.dart';
import '../componentes/contexto_consulta.dart';
import '../componentes/lista_historia_clinica.dart';
import '../componentes/panel_antecedentes.dart';
import '../../../l10n/idioma_app.dart';

class RegistrarConsultaMedicaView extends StatefulWidget {
  const RegistrarConsultaMedicaView({
    super.key,
    this.repositorio,
    this.sesion,
    this.idReservaInicial,
    this.cedulaPacienteInicial,
  }) : _agenda = null,
       especialidades = null,
       repositorioEspecialidades = null,
       hoy = null,
       repositorioHistoria = null,
       onRegistrada = null;

  /// Solo con reserva: se llama con el mensaje de éxito al registrar la
  /// consulta (p. ej. para ir al inicio y mostrarlo ahí). Null → el mensaje
  /// queda en el formulario.
  final ValueChanged<String>? onRegistrada;

  /// Solo con reserva: de dónde salen las enfermedades, alergias e historia
  /// clínica del paciente, que se muestran a los lados del formulario. Null →
  /// sin esos paneles.
  final HistoriaClinicaMedicoRepository? repositorioHistoria;

  RegistrarConsultaMedicaView.agenda({
    super.key,
    this.sesion,
    this.repositorio,
    required ReservaOrden reserva,
    required BorradorConsulta borrador,
    required VoidCallback onVolver,
    this.especialidades,
    this.repositorioEspecialidades,
    this.hoy,
    this.repositorioHistoria,
    this.onRegistrada,
  }) : _agenda = (reserva: reserva, borrador: borrador, onVolver: onVolver),
       idReservaInicial = reserva.id,
       cedulaPacienteInicial = reserva.cedulaPaciente;

  final ({
    ReservaOrden reserva,
    BorradorConsulta borrador,
    VoidCallback onVolver,
  })?
  _agenda;

  /// Para la sección de pases (solo con reserva): especialidades ya cargadas
  /// o de dónde pedirlas; null → la fábrica real al abrir «Agregar pase».
  final List<Especialidad>? especialidades;
  final EspecialidadRepository? repositorioEspecialidades;

  /// Reloj de la sección de pases para tests; null → hoy.
  final DateTime? hoy;

  final ConsultaRepository? repositorio;

  /// Sesión del app (CU 1.1), que alimenta al `TokenProviderSesion` dentro de
  /// `crearConsultaRepository`; `null` en tests (que inyectan su fake repo y
  /// jamás tocan el cable de la fábrica).
  final SesionActual? sesion;
  final int? idReservaInicial;
  final String? cedulaPacienteInicial;

  @override
  State<RegistrarConsultaMedicaView> createState() =>
      _RegistrarConsultaMedicaViewState();
}

class _RegistrarConsultaMedicaViewState
    extends State<RegistrarConsultaMedicaView> {
  final _formKey = GlobalKey<FormState>();

  late final _cedulaController = TextEditingController(
    text: widget.cedulaPacienteInicial,
  );
  late final _reservaController = TextEditingController(
    text: widget.idReservaInicial?.toString(),
  );
  late final _motivoController = TextEditingController(
    text: widget._agenda?.borrador.motivo,
  );
  late final _diagnosticoController = TextEditingController(
    text: widget._agenda?.borrador.diagnostico,
  );
  late final _tratamientoController = TextEditingController(
    text: widget._agenda?.borrador.tratamiento,
  );
  late final _seguimientoController = TextEditingController(
    text: widget._agenda?.borrador.seguimiento,
  );
  late final _otrosDatosController = TextEditingController(
    text: widget._agenda?.borrador.otrosDatos,
  );

  final _cedulaFocusNode = FocusNode();
  final _reservaFocusNode = FocusNode();
  final _motivoFocusNode = FocusNode();
  final _diagnosticoFocusNode = FocusNode();
  final _tratamientoFocusNode = FocusNode();
  final _seguimientoFocusNode = FocusNode();
  final _otrosDatosFocusNode = FocusNode();

  late final ConsultaRepository _repositorio =
      widget.repositorio ?? crearConsultaRepository(sesion: widget.sesion);

  bool _guardando = false;
  (TipoBanner, String)? _banner;

  /// Enfermedades y alergias guardadas del paciente (panel izquierdo).
  AntecedentesPaciente? _antecedentes;
  bool _cargandoAntecedentes = false;
  String? _errorAntecedentes;

  /// La historia clínica (panel derecho) ocupa más que el formulario.
  bool _historiaExpandida = false;

  /// En pantallas angostas la historia va al final y se despliega a pedido.
  bool _historiaVisible = false;

  /// Paciente de la reserva, si hay paneles de enfermedades e historia.
  int? get _pacientePaneles => widget.repositorioHistoria == null
      ? null
      : widget._agenda?.reserva.pacienteId;

  @override
  void initState() {
    super.initState();
    if (_pacientePaneles != null) _cargarAntecedentes();
  }

  Future<void> _cargarAntecedentes() async {
    final pacienteId = _pacientePaneles;
    final repositorio = widget.repositorioHistoria;
    if (pacienteId == null || repositorio == null) return;
    setState(() {
      _cargandoAntecedentes = true;
      _errorAntecedentes = null;
    });
    try {
      final antecedentes = await repositorio.antecedentes(pacienteId);
      if (mounted) setState(() => _antecedentes = antecedentes);
    } on ApiError catch (error) {
      if (mounted) setState(() => _errorAntecedentes = error.mensajeDeBackend);
    } on FormatException catch (error) {
      if (mounted) setState(() => _errorAntecedentes = error.message);
    } finally {
      if (mounted) setState(() => _cargandoAntecedentes = false);
    }
  }

  @override
  void dispose() {
    _cedulaController.dispose();
    _reservaController.dispose();
    _motivoController.dispose();
    _diagnosticoController.dispose();
    _tratamientoController.dispose();
    _seguimientoController.dispose();
    _otrosDatosController.dispose();

    _cedulaFocusNode.dispose();
    _reservaFocusNode.dispose();
    _motivoFocusNode.dispose();
    _diagnosticoFocusNode.dispose();
    _tratamientoFocusNode.dispose();
    _seguimientoFocusNode.dispose();
    _otrosDatosFocusNode.dispose();
    super.dispose();
  }

  bool get _registrada => widget._agenda?.borrador.consultaRegistrada != null;

  /// Pases solo hasta [diasParaOtorgarPases] días después de la consulta.
  bool _admitePases(ReservaOrden reserva) =>
      admitePasesDesde(reserva.fecha, hoy: widget.hoy);

  void _conservarBorrador() {
    final borrador = widget._agenda?.borrador;
    if (borrador == null || _registrada) return;
    borrador.motivo = _motivoController.text;
    borrador.diagnostico = _diagnosticoController.text;
    borrador.tratamiento = _tratamientoController.text;
    borrador.seguimiento = _seguimientoController.text;
    borrador.otrosDatos = _otrosDatosController.text;
  }

  void _limpiar({bool limpiarBanner = true}) {
    _formKey.currentState?.reset();
    if (widget._agenda == null) {
      _cedulaController.clear();
      _reservaController.clear();
    }
    _motivoController.clear();
    _diagnosticoController.clear();
    _tratamientoController.clear();
    _seguimientoController.clear();
    _otrosDatosController.clear();
    _conservarBorrador();
    final borrador = widget._agenda?.borrador;
    if (borrador != null && !_registrada) {
      setState(() {
        borrador.pases = [];
        borrador.enfermedades.limpiar();
        borrador.alergias.limpiar();
      });
    }
    if (limpiarBanner) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      setState(() {
        _banner = null;
      });
    }
  }

  Future<void> _confirmar() async {
    if (_guardando || _registrada) return;
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _guardando = true;
      _banner = null;
    });

    try {
      final cedula = _cedulaController.text.replaceAll(RegExp(r'[^0-9]'), '');
      final idReserva = int.parse(_reservaController.text.trim());
      final motivo = _motivoController.text.trim();
      final diagnostico = _diagnosticoController.text.trim();
      final tratamiento = _tratamientoController.text.trim();
      final seguimiento = _seguimientoController.text.trim();
      final otrosDatos = _otrosDatosController.text.trim().isEmpty
          ? null
          : _otrosDatosController.text.trim();
      final agenda = widget._agenda;
      final pases = agenda != null && _admitePases(agenda.reserva)
          ? agenda.borrador.pases
          : const <PaseSolicitado>[];
      // Los cambios en enfermedades y alergias viajan con la consulta: solo
      // se guardan si la consulta se registra.
      final conAntecedentes = agenda != null && _antecedentes != null;

      final consulta = await _repositorio.registrarConsulta(
        cedulaPaciente: cedula,
        idReserva: idReserva,
        motivoConsulta: motivo,
        diagnostico: diagnostico,
        tratamientoIndicado: tratamiento,
        instruccionesSeguimiento: seguimiento,
        otrosDatos: otrosDatos,
        pases: pases,
        enfermedades: conAntecedentes ? agenda.borrador.enfermedades : null,
        alergias: conAntecedentes ? agenda.borrador.alergias : null,
      );

      if (!mounted) return;
      setState(() {
        final borrador = widget._agenda?.borrador;
        if (borrador != null) {
          borrador.consultaRegistrada = consulta;
          if (_antecedentes case final guardados? when conAntecedentes) {
            _antecedentes = AntecedentesPaciente(
              enfermedades: borrador.enfermedades.aplicadoA(
                guardados.enfermedades,
              ),
              alergias: borrador.alergias.aplicadoA(guardados.alergias),
            );
            borrador.enfermedades.limpiar();
            borrador.alergias.limpiar();
          }
        }
        _banner = (
          TipoBanner.exito,
          textosActuales.medConsultaRegistradaConPases(
            consulta.id,
            pases.length,
          ),
        );
      });
      if (widget.onRegistrada case final alRegistrar?) {
        alRegistrar(_banner!.$2);
        return;
      }
      if (widget._agenda == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              textosActuales.medConsultaRegistradaConPases(consulta.id, 0),
            ),
            backgroundColor: AppTheme.exito,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      if (widget._agenda == null) _limpiar(limpiarBanner: false);
    } on ApiError catch (error) {
      if (!mounted) return;
      setState(() {
        _banner = (TipoBanner.error, error.mensajeDeBackend);
      });
      if (widget._agenda == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.mensajeDeBackend),
            backgroundColor: AppTheme.peligro,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;
      final mensaje =
          textosActuales.medErrorInesperadoRegistrar(error);
      setState(() {
        _banner = (TipoBanner.error, mensaje);
      });
      if (widget._agenda == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(mensaje),
            backgroundColor: AppTheme.peligro,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _guardando = false;
        });
      }
    }
  }

  Widget _buildEtiqueta(String texto, {FocusNode? focusNode}) {
    final contenido = Text(texto, style: AppTheme.etiquetaCampo);

    if (focusNode == null) return contenido;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => focusNode.requestFocus(),
        child: contenido,
      ),
    );
  }

  Widget _buildCampo({
    required String etiqueta,
    required FocusNode focusNode,
    required Widget campo,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppTheme.espacioSm,
      children: [
        _buildEtiqueta(etiqueta, focusNode: focusNode),
        campo,
      ],
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final esMovil = constraints.maxWidth < AppTheme.anchoMovil;
      final paddingResponsivo = EdgeInsets.all(
        esMovil ? AppTheme.espacioMd : AppTheme.espacioLg,
      );
      final cuerpo = _cuerpo(constraints, paddingResponsivo);
      final agenda = widget._agenda;
      if (agenda == null) return cuerpo;
      // Con reserva: «Volver» y los datos de la consulta quedan fijos arriba,
      // a lo ancho; debajo se desplaza el resto.
      final margen = paddingResponsivo.left;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            key: const Key('consulta-encabezado-fijo'),
            padding: EdgeInsets.fromLTRB(margen, margen, margen, 0),
            child: ContextoConsulta(
              reserva: agenda.reserva,
              mostrarVolver: true,
              onVolver: _guardando ? null : agenda.onVolver,
            ),
          ),
          Expanded(child: cuerpo),
        ],
      );
    },
  );

  Widget _cuerpo(BoxConstraints constraints, EdgeInsets paddingResponsivo) {
    final pacienteId = _pacientePaneles;
    if (pacienteId == null) {
      return SingleChildScrollView(
        padding: paddingResponsivo,
        child: _centrado(_columnaFormulario(paddingResponsivo)),
      );
    }
    // Angosta: todo en una columna; las enfermedades y alergias antes del
    // formulario y la historia al final, desplegable.
    if (constraints.maxWidth < AppTheme.anchoConsultaTresColumnas) {
      return SingleChildScrollView(
        padding: paddingResponsivo,
        child: _centrado(
          _columnaFormulario(
            paddingResponsivo,
            antes: _panelAntecedentes(),
            despues: _panelHistoria(pacienteId, apilada: true),
          ),
        ),
      );
    }
    // Ancha: tres columnas, cada una con su propio desplazamiento.
    final anchoHistoria = _historiaExpandida
        ? (constraints.maxWidth - AppTheme.anchoPanelAntecedentes) * 0.6
        : AppTheme.anchoPanelHistoriaConsulta;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: AppTheme.anchoPanelAntecedentes + AppTheme.espacioLg,
          child: SingleChildScrollView(
            key: const Key('consulta-columna-antecedentes'),
            primary: false,
            padding: const EdgeInsets.only(
              left: AppTheme.espacioLg,
              top: AppTheme.espacioLg,
              bottom: AppTheme.espacioLg,
            ),
            child: _panelAntecedentes(),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            key: const Key('consulta-columna-formulario'),
            padding: paddingResponsivo,
            child: _centrado(_columnaFormulario(paddingResponsivo)),
          ),
        ),
        SizedBox(
          width: anchoHistoria,
          child: SingleChildScrollView(
            key: const Key('consulta-columna-historia'),
            primary: false,
            padding: const EdgeInsets.only(
              right: AppTheme.espacioLg,
              top: AppTheme.espacioLg,
              bottom: AppTheme.espacioLg,
            ),
            child: _panelHistoria(pacienteId, apilada: false),
          ),
        ),
      ],
    );
  }

  Widget _centrado(Widget child) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: AppTheme.anchoFormularioAmplio,
      ),
      child: child,
    ),
  );

  /// Enfermedades y alergias del paciente; se editan hasta confirmar.
  Widget _panelAntecedentes() {
    final borrador = widget._agenda!.borrador;
    return PanelAntecedentes(
      guardados: _antecedentes,
      cargando: _cargandoAntecedentes,
      error: _errorAntecedentes,
      onReintentar: _cargarAntecedentes,
      cambios: _registrada ? null : borrador.cambios,
      habilitado: !_guardando,
      onCambiar: () => setState(() {}),
    );
  }

  /// Historia clínica del paciente. A la derecha del formulario se puede
  /// expandir; [apilada] (pantalla angosta) se despliega a pedido.
  Widget _panelHistoria(int pacienteId, {required bool apilada}) {
    final visible = !apilada || _historiaVisible;
    return Column(
      key: const Key('consulta-historia'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppTheme.espacioSm,
      children: [
        Row(
          spacing: AppTheme.espacioSm,
          children: [
             Icon(Icons.history_edu, color: AppTheme.paleta(context).primario),
            Expanded(
              child: Text(textosActuales.pacHistoriaClinica, style: AppTheme.tituloSeccion),
            ),
            if (apilada)
              TextButton(
                key: const Key('consulta-ver-historia'),
                onPressed: () =>
                    setState(() => _historiaVisible = !_historiaVisible),
                child: Text(_historiaVisible ? textosActuales.comunOcultar : textosActuales.comunVer),
              )
            else
              IconButton(
                key: const Key('consulta-expandir-historia'),
                tooltip: _historiaExpandida
                    ? textosActuales.medContraerHistoria
                    : textosActuales.medExpandirHistoria,
                onPressed: () =>
                    setState(() => _historiaExpandida = !_historiaExpandida),
                icon: Icon(
                  _historiaExpandida
                      ? Icons.close_fullscreen
                      : Icons.open_in_full,
                ),
              ),
          ],
        ),
        if (visible) ...[
          Text(
            textosActuales.medTodasLasConsultas,
            style: AppTheme.textoAyudaCampo,
          ),
          ListaHistoriaClinica(
            pacienteId: pacienteId,
            repositorio: widget.repositorioHistoria!,
          ),
        ],
      ],
    );
  }

  Widget _columnaFormulario(
    EdgeInsets paddingResponsivo, {
    Widget? antes,
    Widget? despues,
  }) {
    final agenda = widget._agenda;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppTheme.espacioLg,
      children: [
        // Encabezado superior
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppTheme.espacioXs,
          children: [
            Text(textosActuales.medEtiquetaConsulta, style: AppTheme.migaCategoria),
            Text(
              textosActuales.medRegistrarDatosTitulo,
              style: AppTheme.tituloPagina,
            ),
            Text(
              textosActuales.medRegistrarDatosExplicacion,
              style: AppTheme.descripcionPagina,
            ),
          ],
        ),

        if (_banner case final banner?)
          BannerMensaje(tipo: banner.$1, texto: banner.$2),

        ?antes,

        // Tarjeta principal
        Tarjeta(
          padding: paddingResponsivo,
          child: Form(
            key: _formKey,
            onChanged: _conservarBorrador,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppTheme.espacioLg,
              children: [
                // Cabecera interna: Título y separador
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppTheme.espacioMd,
                  children: [
                    Text(
                      textosActuales.medDatosConsultaRealizada,
                      style: AppTheme.tituloSeccion,
                    ),
                    Divider(),
                  ],
                ),

                // En la agenda, la identidad viene de la reserva.
                if (agenda == null)
                  _buildCampo(
                    etiqueta: textosActuales.medCedulaPacienteObligatoria,
                    focusNode: _cedulaFocusNode,
                    campo: TextFormField(
                      readOnly: _guardando || _registrada,
                      controller: _cedulaController,
                      focusNode: _cedulaFocusNode,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        hintText:
                            textosActuales.medCedulaEjemplo,
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return textosActuales.medIngresaCedula;
                        }
                        if (!RegExp(r'^[0-9.\-\s]+$').hasMatch(val.trim())) {
                          return textosActuales.medCedulaSoloNumeros;
                        }
                        final soloDigitos = val.replaceAll(
                          RegExp(r'[^0-9]'),
                          '',
                        );
                        if (soloDigitos.length < 7 || soloDigitos.length > 8) {
                          return textosActuales.medCedulaDigitos;
                        }
                        return null;
                      },
                    ),
                  ),

                if (agenda == null)
                  _buildCampo(
                    etiqueta: textosActuales.medIdReservaObligatorio,
                    focusNode: _reservaFocusNode,
                    campo: TextFormField(
                      readOnly: _guardando || _registrada,
                      controller: _reservaController,
                      focusNode: _reservaFocusNode,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        hintText: textosActuales.medIdReservaEjemplo,
                        prefixIcon: Icon(Icons.confirmation_number_outlined),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return textosActuales.medIngresaIdReserva;
                        }
                        final n = int.tryParse(val.trim());
                        if (n == null || n <= 0) {
                          return textosActuales.medIdReservaInvalido;
                        }
                        return null;
                      },
                    ),
                  ),

                // Motivo de la consulta
                _buildCampo(
                  etiqueta: textosActuales.medMotivoObligatorio,
                  focusNode: _motivoFocusNode,
                  campo: TextFormField(
                    readOnly: _guardando || _registrada,
                    controller: _motivoController,
                    focusNode: _motivoFocusNode,
                    minLines: 3,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: textosActuales.medMotivoAyuda,
                    ),
                    validator: (val) => val == null || val.trim().isEmpty
                        ? textosActuales.medIngresaMotivo
                        : null,
                  ),
                ),

                // Diagnóstico
                _buildCampo(
                  etiqueta: textosActuales.medDiagnosticoObligatorio,
                  focusNode: _diagnosticoFocusNode,
                  campo: TextFormField(
                    readOnly: _guardando || _registrada,
                    controller: _diagnosticoController,
                    focusNode: _diagnosticoFocusNode,
                    minLines: 3,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: textosActuales.medDiagnosticoAyuda,
                    ),
                    validator: (val) => val == null || val.trim().isEmpty
                        ? textosActuales.medIngresaDiagnostico
                        : null,
                  ),
                ),

                // Tratamiento indicado
                _buildCampo(
                  etiqueta: textosActuales.medTratamientoObligatorio,
                  focusNode: _tratamientoFocusNode,
                  campo: TextFormField(
                    readOnly: _guardando || _registrada,
                    controller: _tratamientoController,
                    focusNode: _tratamientoFocusNode,
                    minLines: 3,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: textosActuales.medTratamientoAyuda,
                    ),
                    validator: (val) => val == null || val.trim().isEmpty
                        ? textosActuales.medIngresaTratamiento
                        : null,
                  ),
                ),

                // Instrucciones de seguimiento
                _buildCampo(
                  etiqueta: textosActuales.medSeguimientoObligatorio,
                  focusNode: _seguimientoFocusNode,
                  campo: TextFormField(
                    readOnly: _guardando || _registrada,
                    controller: _seguimientoController,
                    focusNode: _seguimientoFocusNode,
                    minLines: 3,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: textosActuales.medSeguimientoAyuda,
                    ),
                    validator: (val) => val == null || val.trim().isEmpty
                        ? textosActuales.medIngresaSeguimiento
                        : null,
                  ),
                ),

                // Otros datos u observaciones (opcional)
                _buildCampo(
                  etiqueta: textosActuales.medOtrosDatosOpcional,
                  focusNode: _otrosDatosFocusNode,
                  campo: TextFormField(
                    readOnly: _guardando || _registrada,
                    controller: _otrosDatosController,
                    focusNode: _otrosDatosFocusNode,
                    minLines: 2,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: textosActuales.medOtrosDatosAyuda,
                    ),
                  ),
                ),

                // Pases: se otorgan al confirmar la consulta.
                if (agenda != null) ...[
                  const Divider(),
                  SeccionPases(
                    especialidadConsultaId: agenda.reserva.especialidadId,
                    pendientes: agenda.borrador.pases,
                    onCambiar: (pases) =>
                        setState(() => agenda.borrador.pases = pases),
                    habilitado:
                        !_guardando &&
                        !_registrada &&
                        _admitePases(agenda.reserva),
                    estadoPendientes: _registrada
                        ? textosActuales.medOtorgado
                        : textosActuales.medSeOtorgaAlConfirmar,
                    descripcion: _admitePases(agenda.reserva)
                        ? null
                        : textosActuales.medFueraPlazoPases(diasParaOtorgarPases),
                    especialidades: widget.especialidades,
                    repositorioEspecialidades: widget.repositorioEspecialidades,
                    sesion: widget.sesion,
                    hoy: widget.hoy,
                  ),
                ],

                // Separador antes de botones
                const Divider(),

                LayoutBuilder(
                  builder: (context, espacio) {
                    final confirmar = FilledButton.icon(
                      onPressed: _guardando || _registrada ? null : _confirmar,
                      icon: const Icon(Icons.check_circle_outline),
                      label: Text(
                        _registrada
                            ? textosActuales.medConsultaRegistrada
                            : _guardando
                            ? textosActuales.medRegistrandoConsulta
                            : textosActuales.medConfirmarRegistrar,
                        textAlign: TextAlign.center,
                      ),
                    );
                    final limpiar = OutlinedButton.icon(
                      onPressed: _guardando || _registrada
                          ? null
                          : () => _limpiar(),
                      icon: const Icon(Icons.cleaning_services_outlined),
                      label: Text(textosActuales.comunLimpiar),
                    );
                    if (espacio.maxWidth < AppTheme.anchoMovil) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: AppTheme.espacioSm,
                        children: [confirmar, limpiar],
                      );
                    }
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      spacing: AppTheme.espacioMd,
                      children: [
                        Flexible(child: limpiar),
                        Flexible(child: confirmar),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),

        ?despues,
      ],
    );
  }
}
