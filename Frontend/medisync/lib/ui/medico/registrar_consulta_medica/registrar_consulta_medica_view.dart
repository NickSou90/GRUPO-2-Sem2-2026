import 'package:flutter/material.dart';

import '../../../data/repositories/consulta_repo.dart';
import '../../../data/services/api_error.dart';
import '../../../data/services/sesion_actual.dart';
import '../../componentes/banner_mensaje.dart';
import '../../../domain/models/agenda.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import '../turnos/agenda_medica.dart';
import '../componentes/contexto_consulta.dart';
import 'consulta_agenda_view.dart';

class RegistrarConsultaMedicaView extends StatefulWidget {
  const RegistrarConsultaMedicaView({
    super.key,
    this.repositorio,
    this.sesion,
    this.idReservaInicial,
    this.cedulaPacienteInicial,
  }) : _agenda = null,
       esDemostracion = false;

  RegistrarConsultaMedicaView.agenda({
    super.key,
    this.sesion,
    this.repositorio,
    this.esDemostracion = false,
    required ReservaOrden reserva,
    required BorradorConsulta borrador,
    required VoidCallback onVolver,
    required VoidCallback onOtorgarPase,
  }) : _agenda = (
         reserva: reserva,
         borrador: borrador,
         onVolver: onVolver,
         onOtorgarPase: onOtorgarPase,
       ),
       idReservaInicial = reserva.id,
       cedulaPacienteInicial = reserva.cedulaPaciente;

  final ({
    ReservaOrden reserva,
    BorradorConsulta borrador,
    VoidCallback onVolver,
    VoidCallback onOtorgarPase,
  })?
  _agenda;

  final ConsultaRepository? repositorio;
  final bool esDemostracion;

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
    if (limpiarBanner) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      setState(() {
        _banner = null;
      });
    }
  }

  Future<void> _confirmar({bool abrirPase = false}) async {
    if (_guardando) return;
    if (_registrada) {
      if (abrirPase) widget._agenda?.onOtorgarPase();
      return;
    }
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

      final consulta = await _repositorio.registrarConsulta(
        cedulaPaciente: cedula,
        idReserva: idReserva,
        motivoConsulta: motivo,
        diagnostico: diagnostico,
        tratamientoIndicado: tratamiento,
        instruccionesSeguimiento: seguimiento,
        otrosDatos: otrosDatos,
      );

      if (!mounted) return;
      setState(() {
        final borrador = widget._agenda?.borrador;
        if (borrador != null) {
          borrador.consultaRegistrada = consulta;
          borrador.validada = true;
        }
        _banner = (
          TipoBanner.exito,
          'Consulta médica #${consulta.id} registrada con éxito.',
        );
      });
      if (widget._agenda == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Consulta médica #${consulta.id} registrada con éxito.',
            ),
            backgroundColor: AppTheme.exito,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      if (widget._agenda == null) _limpiar(limpiarBanner: false);
      if (abrirPase) widget._agenda?.onOtorgarPase();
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
          'Ocurrió un error inesperado al registrar la consulta: $error';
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
  Widget build(BuildContext context) {
    final agenda = widget._agenda;
    if (agenda != null && widget.esDemostracion) {
      return ConsultaAgendaView(
        reserva: agenda.reserva,
        borrador: agenda.borrador,
        onVolver: agenda.onVolver,
        onOtorgarPase: agenda.onOtorgarPase,
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final esMovil = constraints.maxWidth < AppTheme.anchoMovil;
        final paddingResponsivo = EdgeInsets.all(
          esMovil ? AppTheme.espacioMd : AppTheme.espacioLg,
        );

        return SingleChildScrollView(
          padding: paddingResponsivo,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppTheme.anchoFormularioAmplio,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppTheme.espacioLg,
                children: [
                  if (agenda != null) ...[
                    TextButton.icon(
                      onPressed: _guardando ? null : agenda.onVolver,
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('Volver a Mis turnos'),
                    ),
                    ContextoConsulta(reserva: agenda.reserva),
                  ],
                  // Encabezado superior
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppTheme.espacioXs,
                    children: [
                      Text(
                        'MÉDICO · CONSULTA CLÍNICA',
                        style: AppTheme.migaCategoria,
                      ),
                      Text(
                        'Registrar datos de consulta médica',
                        style: AppTheme.tituloPagina,
                      ),
                      Text(
                        'Registra en la historia clínica del paciente los datos de la consulta realizada e indica diagnóstico, tratamiento y seguimiento.',
                        style: AppTheme.descripcionPagina,
                      ),
                    ],
                  ),

                  if (_banner case final banner?)
                    BannerMensaje(tipo: banner.$1, texto: banner.$2),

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
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: AppTheme.espacioMd,
                            children: [
                              Text(
                                'Datos de la consulta realizada',
                                style: AppTheme.tituloSeccion,
                              ),
                              Divider(),
                            ],
                          ),

                          // En la agenda, la identidad viene de la reserva.
                          if (agenda == null)
                            _buildCampo(
                              etiqueta: 'Cédula de identidad del paciente *',
                              focusNode: _cedulaFocusNode,
                              campo: TextFormField(
                                readOnly: _guardando || _registrada,
                                controller: _cedulaController,
                                focusNode: _cedulaFocusNode,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  hintText: 'Si la cédula es 1.234.567-8, ingresa: 12345678',
                                  prefixIcon: Icon(Icons.badge_outlined),
                                ),
                                validator: (val) {
                                  if (val == null || val.trim().isEmpty) {
                                    return 'Ingrese la cédula del paciente';
                                  }
                                  if (!RegExp(r'^[0-9.\-\s]+$')
                                      .hasMatch(val.trim())) {
                                    return 'Ingrese la cédula usando solo números, puntos o guion';
                                  }
                                  final soloDigitos = val.replaceAll(
                                    RegExp(r'[^0-9]'),
                                    '',
                                  );
                                  if (soloDigitos.length < 7 ||
                                      soloDigitos.length > 8) {
                                    return 'La cédula debe contener 7 u 8 dígitos numéricos';
                                  }
                                  return null;
                                },
                              ),
                            ),

                          if (agenda == null)
                            _buildCampo(
                              etiqueta: 'Identificador de la reserva *',
                              focusNode: _reservaFocusNode,
                              campo: TextFormField(
                                readOnly: _guardando || _registrada,
                                controller: _reservaController,
                                focusNode: _reservaFocusNode,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  hintText: 'Ej. 28',
                                  prefixIcon: Icon(
                                    Icons.confirmation_number_outlined,
                                  ),
                                ),
                                validator: (val) {
                                  if (val == null || val.trim().isEmpty) {
                                    return 'Ingrese el identificador de la reserva';
                                  }
                                  final n = int.tryParse(val.trim());
                                  if (n == null || n <= 0) {
                                    return 'Ingrese un identificador de reserva válido';
                                  }
                                  return null;
                                },
                              ),
                            ),

                          // Motivo de la consulta
                          _buildCampo(
                            etiqueta: 'Motivo de la consulta *',
                            focusNode: _motivoFocusNode,
                            campo: TextFormField(
                              readOnly: _guardando || _registrada,
                              controller: _motivoController,
                              focusNode: _motivoFocusNode,
                              minLines: 3,
                              maxLines: 4,
                              decoration: const InputDecoration(
                                hintText: 'Describa el motivo expresado por el paciente o causa de la atención...',
                              ),
                              validator: (val) =>
                                  val == null || val.trim().isEmpty
                                  ? 'Ingrese el motivo de la consulta'
                                  : null,
                            ),
                          ),

                          // Diagnóstico
                          _buildCampo(
                            etiqueta: 'Diagnóstico *',
                            focusNode: _diagnosticoFocusNode,
                            campo: TextFormField(
                              readOnly: _guardando || _registrada,
                              controller: _diagnosticoController,
                              focusNode: _diagnosticoFocusNode,
                              minLines: 3,
                              maxLines: 4,
                              decoration: const InputDecoration(
                                hintText: 'Diagnóstico clínico, hallazgos médicos o impresión diagnóstica...',
                              ),
                              validator: (val) =>
                                  val == null || val.trim().isEmpty
                                  ? 'Ingrese el diagnóstico'
                                  : null,
                            ),
                          ),

                          // Tratamiento indicado
                          _buildCampo(
                            etiqueta: 'Tratamiento indicado *',
                            focusNode: _tratamientoFocusNode,
                            campo: TextFormField(
                              readOnly: _guardando || _registrada,
                              controller: _tratamientoController,
                              focusNode: _tratamientoFocusNode,
                              minLines: 3,
                              maxLines: 4,
                              decoration: const InputDecoration(
                                hintText: 'Medicamentos, dosis, pautas terapéuticas o procedimientos a seguir...',
                              ),
                              validator: (val) =>
                                  val == null || val.trim().isEmpty
                                  ? 'Ingrese el tratamiento indicado'
                                  : null,
                            ),
                          ),

                          // Instrucciones de seguimiento
                          _buildCampo(
                            etiqueta: 'Instrucciones de seguimiento *',
                            focusNode: _seguimientoFocusNode,
                            campo: TextFormField(
                              readOnly: _guardando || _registrada,
                              controller: _seguimientoController,
                              focusNode: _seguimientoFocusNode,
                              minLines: 3,
                              maxLines: 4,
                              decoration: const InputDecoration(
                                hintText: 'Pautas de alarma, cuidados complementarios, fecha prevista de próximo control...',
                              ),
                              validator: (val) =>
                                  val == null || val.trim().isEmpty
                                  ? 'Ingrese las instrucciones de seguimiento'
                                  : null,
                            ),
                          ),

                          // Otros datos u observaciones (opcional)
                          _buildCampo(
                            etiqueta: 'Otros datos u observaciones (Opcional)',
                            focusNode: _otrosDatosFocusNode,
                            campo: TextFormField(
                              readOnly: _guardando || _registrada,
                              controller: _otrosDatosController,
                              focusNode: _otrosDatosFocusNode,
                              minLines: 2,
                              maxLines: 4,
                              decoration: const InputDecoration(
                                hintText: 'Observaciones complementarias, antecedentes relevantes...',
                              ),
                            ),
                          ),

                          // Separador antes de botones
                          const Divider(),

                          LayoutBuilder(
                            builder: (context, espacio) {
                              final confirmar = FilledButton.icon(
                                onPressed: _guardando || _registrada
                                    ? null
                                    : _confirmar,
                                icon: const Icon(Icons.check_circle_outline),
                                label: Text(
                                  _registrada
                                      ? 'Consulta registrada'
                                      : _guardando
                                      ? 'Registrando consulta...'
                                      : 'Confirmar y registrar consulta',
                                  textAlign: TextAlign.center,
                                ),
                              );
                              final limpiar = OutlinedButton.icon(
                                onPressed: _guardando || _registrada
                                    ? null
                                    : () => _limpiar(),
                                icon: const Icon(
                                  Icons.cleaning_services_outlined,
                                ),
                                label: const Text('Limpiar'),
                              );
                              if (espacio.maxWidth < AppTheme.anchoMovil) {
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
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
                  if (agenda != null)
                    OutlinedButton.icon(
                      onPressed: _guardando
                          ? null
                          : () => _confirmar(abrirPase: true),
                      icon: const Icon(Icons.north_east),
                      label: Text(
                        agenda.borrador.paseId != null
                            ? 'Ver pase otorgado'
                            : 'Otorgar pase',
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
